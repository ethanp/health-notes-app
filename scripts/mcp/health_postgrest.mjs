// Reads and writes the home server's PostgREST for Health, the same API the
// iPhone app uploads its edits to. PowerSync then sends each written row to the
// app, so a change made here shows up on the phone the next time it syncs.
import { readFileSync } from 'node:fs';
import { join } from 'node:path';

const routeTimeoutMs = 2_000;
const requestTimeoutMs = 30_000;
const rowsPerPage = 1_000;

function settingIn(filePath, pattern) {
  return readFileSync(filePath, 'utf8').match(pattern)?.[1].trim();
}

/** @param {string} appRoot The health app folder. */
export function healthPostgrestUrls(appRoot) {
  const port = settingIn(join(appRoot, 'db', 'infra.yaml'), /^postgrest_port:\s*(\d+)/m);
  const homeServerEnv = join(appRoot, '..', 'ethan_sync', 'home_server.env');
  return ['SERVER_HOST_LAN', 'SERVER_HOST_TAILSCALE']
    .map((hostKey) => settingIn(homeServerEnv, new RegExp(`^${hostKey}=(.+)$`, 'm')))
    .filter(Boolean)
    .map((host) => `http://${host}:${port}`);
}

export class HealthPostgrest {
  /** @param {string[]} baseUrls Most preferred first. */
  constructor(baseUrls) {
    this.baseUrls = baseUrls;
  }

  /** Every row of `table`, deleted ones included, as stored. */
  async allRows(table) {
    const baseUrl = await this.#reachableBaseUrl();
    const rows = [];
    for (;;) {
      const page = await this.#send(baseUrl, 'GET', `/${table}?order=id&limit=${rowsPerPage}&offset=${rows.length}`);
      rows.push(...page);
      if (page.length < rowsPerPage) return rows;
    }
  }

  /**
   * Writes `columns` to `row` only if it is still the version that was read.
   * Returns false, writing nothing, when it was edited or removed since.
   */
  async updateIfUnchanged(table, row, columns) {
    const updated = await this.#send(
      await this.#reachableBaseUrl(), 'PATCH', this.#versionPath(table, row), columns);
    return updated.length === 1;
  }

  /** Same contract as updateIfUnchanged. */
  async removeIfUnchanged(table, row) {
    const removed = await this.#send(
      await this.#reachableBaseUrl(), 'DELETE', this.#versionPath(table, row));
    return removed.length === 1;
  }

  /** Fails, writing nothing, when the id is taken. */
  async insert(table, row) {
    await this.#send(await this.#reachableBaseUrl(), 'POST', `/${table}`, row);
  }

  #versionPath(table, row) {
    return `/${table}?id=eq.${encodeURIComponent(row.id)}&updated_at=eq.${encodeURIComponent(row.updated_at)}`;
  }

  /** Asked on every call: a laptop changes networks. */
  async #reachableBaseUrl() {
    for (const baseUrl of this.baseUrls) {
      try {
        const answer = await fetch(`${baseUrl}/`, { method: 'HEAD', signal: AbortSignal.timeout(routeTimeoutMs) });
        if (answer.ok) return baseUrl;
      } catch {}
    }
    throw new Error('The home server did not answer on the LAN or Tailscale.');
  }

  async #send(baseUrl, method, path, body) {
    const response = await fetch(`${baseUrl}${path}`, {
      method,
      headers: { 'Content-Type': 'application/json', Prefer: 'return=representation' },
      body: body && JSON.stringify(body),
      signal: AbortSignal.timeout(requestTimeoutMs),
    });
    const responseText = await response.text();
    if (!response.ok) throw new Error(`PostgREST ${method} ${path.split('?')[0]}: ${response.status} ${responseText}`);
    return responseText ? JSON.parse(responseText) : [];
  }
}
