// Run with: node --test test/health_mcp_test.mjs
// Drives HealthRecords against an in-memory stand-in for PostgREST.
import assert from 'node:assert/strict';
import { mkdtempSync, rmSync } from 'node:fs';
import { createHmac } from 'node:crypto';
import { createServer } from 'node:http';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { afterEach, beforeEach, test } from 'node:test';
import { HealthChangeLog } from '../scripts/mcp/health_change_log.mjs';
import { HealthPostgrest } from '../scripts/mcp/health_postgrest.mjs';
import { signReadOnlyToken } from '../../ethan_sync/scripts/sync_token.mjs';
import { HealthRecords } from '../scripts/mcp/health_records.mjs';

const stored = '2026-01-05T09:00:00.000001';
const symptom = (major, minor, extra = {}) => ({
  major_component: major, minor_component: minor, severity_level: 6, additional_notes: 'kept', condition_id: null, ...extra,
});
const note = (id, symptoms, extra = {}) => ({
  id, user_id: 'local', date_time: '2026-01-05T08:00:00.000', symptoms_list: JSON.stringify(symptoms),
  drug_doses: '[]', applied_tools: '[]', notes: '', created_at: stored, updated_at: stored, is_deleted: 0, ...extra,
});

const jwtSecret = 'shh';
const decodedPart = (part) => JSON.parse(Buffer.from(part, 'base64url').toString());

/** The header and claims of a token signed with Health's secret; fails on any other. */
function verifiedToken(authorization) {
  const [header, claims, signature] = authorization.replace(/^Bearer /, '').split('.');
  assert.equal(signature, createHmac('sha256', jwtSecret).update(`${header}.${claims}`).digest('base64url'));
  return { header: decodedPart(header), claims: decodedPart(claims) };
}

let requests;
let refusesSignIn;
let tables;
let server;
let changeLogDirectory;
let health;
let beforeNextWrite;

beforeEach(async () => {
  tables = {
    health_notes: [], check_ins: [], conditions: [], condition_entries: [],
    health_tool_categories: [], health_tools: [],
  };
  beforeNextWrite = undefined;
  requests = [];
  refusesSignIn = false;
  server = createServer(async (request, response) => {
    const url = new URL(request.url, 'http://localhost');
    const table = url.pathname.slice(1);
    requests.push({ method: request.method, authorization: request.headers.authorization });
    if (refusesSignIn) return response.writeHead(401).end();
    let body = '';
    for await (const chunk of request) body += chunk;
    const answer = (rows) => response.end(JSON.stringify(rows));
    if (request.method === 'HEAD') return response.end();
    if (request.method === 'GET') {
      const offset = Number(url.searchParams.get('offset'));
      return answer(tables[table].slice(offset, offset + Number(url.searchParams.get('limit'))));
    }
    beforeNextWrite?.();
    beforeNextWrite = undefined;
    if (request.method === 'POST') {
      tables[table].push(JSON.parse(body));
      return answer([JSON.parse(body)]);
    }
    const isAddressed = (row) => ['id', 'updated_at'].every((column) => url.searchParams.get(column) === `eq.${row[column]}`);
    const addressed = tables[table].filter(isAddressed);
    if (request.method === 'PATCH') addressed.forEach((row) => Object.assign(row, JSON.parse(body)));
    if (request.method === 'DELETE') tables[table] = tables[table].filter((row) => !addressed.includes(row));
    return answer(addressed);
  });
  await new Promise((resolve) => server.listen(0, '127.0.0.1', resolve));
  changeLogDirectory = mkdtempSync(join(tmpdir(), 'health_mcp_test_'));
  health = new HealthRecords({
    postgrest: new HealthPostgrest([`http://127.0.0.1:${server.address().port}`], jwtSecret),
    changeLog: new HealthChangeLog(changeLogDirectory),
  });
});

afterEach(() => {
  server.close();
  server.closeAllConnections();
  rmSync(changeLogDirectory, { recursive: true });
});

const symptomsOf = (id) => JSON.parse(tables.health_notes.find((row) => row.id === id).symptoms_list);

test('merging a symptom changes only its name', async () => {
  tables.health_notes = [
    note('merged', [symptom('Panic ', 'at night', { condition_id: 'c1' }), symptom('nausea', 'panic')]),
    note('other', [symptom('panic attack', ''), symptom('anxiety', 'work')]),
  ];
  const untouched = structuredClone(tables.health_notes[1]);
  const outcome = await health.renameSymptom({ from: 'panic', to: 'anxiety' });

  assert.equal(outcome.written, 1);
  assert.deepEqual(symptomsOf('merged'), [symptom('anxiety', 'at night', { condition_id: 'c1' }), symptom('nausea', 'panic')]);
  assert.notEqual(tables.health_notes[0].updated_at, stored);
  assert.deepEqual(tables.health_notes[1], untouched);
});

test('a note listing both symptoms keeps both entries', async () => {
  tables.health_notes = [note('both', [symptom('panic', 'x', { severity_level: 9 }), symptom('anxiety', 'x', { severity_level: 2 })])];
  await health.renameSymptom({ from: 'panic', to: 'anxiety' });
  assert.deepEqual(symptomsOf('both').map((entry) => entry.severity_level), [9, 2]);
});

test('a dry run writes and logs nothing', async () => {
  tables.health_notes = [note('n', [symptom('panic', 'x')])];
  const before = structuredClone(tables);
  assert.deepEqual((await health.renameSymptom({ from: 'panic', to: 'anxiety', dryRun: true })).entriesBySubsymptom, { x: 1 });
  assert.deepEqual(tables, before);
  assert.deepEqual(health.changes({}), []);
});

test('a symptom cannot be renamed to nothing', async () => {
  await assert.rejects(health.renameSymptom({ from: 'panic', to: ' ' }), /symptom name/);
});

test('a note edited on the phone meanwhile is not overwritten', async () => {
  tables.health_notes = [note('n', [symptom('panic', 'x')])];
  beforeNextWrite = () => Object.assign(tables.health_notes[0], { notes: 'from the phone', updated_at: '2026-01-06T00:00:00.000' });
  const outcome = await health.renameSymptom({ from: 'panic', to: 'anxiety' });
  assert.deepEqual(outcome.changedMeanwhile, [{ table: 'health_notes', id: 'n' }]);
  assert.equal(symptomsOf('n')[0].major_component, 'panic');

  await health.renameSymptom({ from: 'panic', to: 'anxiety' });
  assert.equal(symptomsOf('n')[0].major_component, 'anxiety');
  assert.equal(tables.health_notes[0].notes, 'from the phone');
});

test('undo restores what a merge wrote, except notes edited since', async () => {
  tables.health_notes = [note('a', [symptom('panic', 'x')]), note('b', [symptom('panic', 'y')]), note('c', [symptom('anxiety', 'z')])];
  const { changeId } = await health.renameSymptom({ from: 'panic', to: 'anxiety' });
  Object.assign(tables.health_notes[1], { notes: 'later', updated_at: '2030-01-01T00:00:00.000' });
  const outcome = await health.undo({ changeId });
  assert.equal(symptomsOf('a')[0].major_component, 'panic');
  assert.equal(symptomsOf('b')[0].major_component, 'anxiety');
  assert.equal(symptomsOf('c')[0].major_component, 'anxiety');
  assert.deepEqual(outcome.notUndone, [{ table: 'health_notes', id: 'b' }]);
});

test('one malformed record stops the whole batch', async () => {
  const good = { date_time: '2026-01-05', symptoms_list: [{ major_component: 'nausea', severity_level: 3 }] };
  for (const bad of [
    { ...good, date_time: 'yesterday' },
    { ...good, date_time: '2026-02-30' },
    { ...good, symptoms_list: [{ major_component: 'nausea' }] },
    { ...good, symptoms_list: '[]' },
    { ...good, mood: 'fine' },
  ]) await assert.rejects(health.add({ table: 'health_notes', records: [good, bad] }));
  assert.deepEqual(tables.health_notes, []);
});

test('an added note is complete and can be edited, read and undone', async () => {
  const added = await health.add({ table: 'health_notes', records: [{ date_time: '2026-01-05', notes: 'hi' }] });
  const [row] = tables.health_notes;
  assert.deepEqual(
    { ...row, id: 0, created_at: 0, updated_at: 0 },
    { ...note(0, []), date_time: '2026-01-05T00:00:00.000', notes: 'hi', created_at: 0, updated_at: 0 },
  );
  await assert.rejects(health.edit({ table: 'health_notes', edits: [{ id: row.id, changes: { is_deleted: 1 } }] }), /cannot be set/);
  await assert.rejects(health.edit({ table: 'health_notes', edits: [{ id: 'nope', changes: { notes: '' } }] }), /Nothing was changed/);
  assert.equal((await health.read({ table: 'health_notes', since: '2026-01-05', until: '2026-01-05' })).total, 1);
  assert.equal((await health.read({ table: 'health_notes', since: '2026-01-06' })).total, 0);
  await health.undo({ changeId: added.changeId });
  assert.equal((await health.read({ table: 'health_notes' })).total, 0);
});

test('deleting takes the rows the app takes, and undo brings them back', async () => {
  tables.health_tool_categories = [{ id: 'cat', name: 'Calm', updated_at: stored }];
  tables.health_tools = [{ id: 't1', category_id: 'cat', updated_at: stored }, { id: 't2', category_id: 'else', updated_at: stored }];
  tables.check_ins = [{ id: 'ci', updated_at: stored, is_deleted: 0 }];
  tables.condition_entries = [{ id: 'ce', linked_check_in_id: 'ci', updated_at: stored, is_deleted: 0 }];

  const { changeId } = await health.delete({ table: 'health_tool_categories', ids: ['cat'] });
  assert.deepEqual(tables.health_tools.map(({ id }) => id), ['t2']);
  assert.deepEqual(tables.health_tool_categories, []);
  await health.undo({ changeId });
  assert.deepEqual(tables.health_tools.map(({ id }) => id).sort(), ['t1', 't2']);
  assert.equal(tables.health_tool_categories.length, 1);

  await health.delete({ table: 'check_ins', ids: ['ci'] });
  assert.equal(tables.check_ins[0].is_deleted, 1);
  assert.equal(tables.condition_entries[0].is_deleted, 1);
});

test('every request, reads and writes alike, carries a current token for Health', async () => {
  tables.health_notes = [note('a', [symptom('panic', '')])];
  await health.renameSymptom({ from: 'panic', to: 'anxiety' });

  assert.deepEqual([...new Set(requests.map(({ method }) => method))].sort(), ['GET', 'HEAD', 'PATCH']);
  for (const { authorization } of requests) {
    const { header, claims } = verifiedToken(authorization);
    assert.equal(header.kid, 'health-dev-key');
    assert.equal(claims.role, 'health_with_token');
    assert.ok(claims.exp > Date.now() / 1000);
  }
});

test('a refused sign-in is reported as one, not as a server out of reach', async () => {
  refusesSignIn = true;
  await assert.rejects(health.read({ table: 'conditions' }), /refused Health's sign-in \(401\)/);
});

test("the token another app holds names Health's read-only role and no PowerSync audience", () => {
  const { claims } = verifiedToken(signReadOnlyToken({ secret: jwtSecret, appName: 'health', heldBy: 'workouts' }));
  assert.equal(claims.role, 'health_read_only');
  assert.equal(claims.sub, 'workouts');
  assert.ok(!('aud' in claims));
});
