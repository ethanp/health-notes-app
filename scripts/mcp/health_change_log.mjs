// Every change the MCP server makes, with each row before and after it, kept on
// this Mac so a change can be undone. The files hold private health data, so
// they stay out of the repo and are readable only by their owner.
import { mkdirSync, readdirSync, readFileSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';

export class HealthChangeLog {
  /** @param {string} directory Created when the first change is recorded. */
  constructor(directory) {
    this.directory = directory;
  }

  /**
   * Call before writing, so a change that stops halfway can still be undone.
   * `rowWrites` are { table, before, after }: before is null for an added row,
   * after is null for a removed one. Returns the change's id.
   */
  record(summary, rowWrites) {
    mkdirSync(this.directory, { recursive: true, mode: 0o700 });
    const madeAt = new Date();
    const stamp = madeAt.toISOString().replace(/[:.]/g, '-');
    for (let sameInstant = 0; ; sameInstant++) {
      const changeId = sameInstant ? `${stamp}-${sameInstant}` : stamp;
      try {
        writeFileSync(
          this.#file(changeId),
          JSON.stringify({ changeId, madeAt: madeAt.toISOString(), summary, rowWrites }),
          { mode: 0o600, flag: 'wx' },
        );
        return changeId;
      } catch (error) {
        if (error.code !== 'EEXIST') throw error;
      }
    }
  }

  read(changeId) {
    if (!/^[0-9TZ-]+$/.test(changeId)) throw new Error(`${changeId} is not a change id. Call list_changes.`);
    try {
      return JSON.parse(readFileSync(this.#file(changeId), 'utf8'));
    } catch (error) {
      if (error.code === 'ENOENT') throw new Error(`No change ${changeId}. Call list_changes.`);
      throw error;
    }
  }

  /** Newest first. */
  latest(limit) {
    let fileNames;
    try {
      fileNames = readdirSync(this.directory);
    } catch (error) {
      if (error.code === 'ENOENT') return [];
      throw error;
    }
    return fileNames
      .filter((fileName) => fileName.endsWith('.json'))
      .sort()
      .reverse()
      .slice(0, limit)
      .map((fileName) => this.read(fileName.slice(0, -'.json'.length)));
  }

  #file(changeId) {
    return join(this.directory, `${changeId}.json`);
  }
}
