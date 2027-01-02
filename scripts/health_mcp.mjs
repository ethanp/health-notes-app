#!/usr/bin/env node
// Stdio MCP server for Health: lets an agent read and change symptoms, notes,
// check-ins, conditions, medication schedules and tools. Health has no Mac app
// to ask, so this talks to the home server the way the phone does; see
// mcp/health_postgrest.mjs.
import { homedir } from 'node:os';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { runStdioMcpServer } from '../../ethan_sync/scripts/stdio_mcp.mjs';
import { HealthChangeLog } from './mcp/health_change_log.mjs';
import { HealthPostgrest, healthJwtSecret, healthPostgrestUrls } from './mcp/health_postgrest.mjs';
import { HealthRecords } from './mcp/health_records.mjs';
import { healthTables } from './mcp/health_tables.mjs';

const appRoot = join(dirname(fileURLToPath(import.meta.url)), '..');

const healthRecords = new HealthRecords({
  postgrest: new HealthPostgrest(healthPostgrestUrls(appRoot), healthJwtSecret(appRoot)),
  changeLog: new HealthChangeLog(join(homedir(), 'Library', 'Application Support', 'health_mcp', 'changes')),
});

const text = (description) => ({ type: 'string', minLength: 1, description });
const list = (items, maxItems) => ({ type: 'array', items, minItems: 1, maxItems });
const object = (properties, required = []) => ({ type: 'object', properties, required, additionalProperties: false });
const anyFields = (description) => ({ type: 'object', additionalProperties: true, description });

const table = { type: 'string', enum: Object.keys(healthTables) };
const since = text('Date or time, inclusive, e.g. 2026-12-01.');
const until = text('Date or time, inclusive; a date covers that whole day.');

const recordShapes = [
  'health_notes {date_time, symptoms_list: [{major_component: the symptom, minor_component: its subsymptom, severity_level 1-10, additional_notes, condition_id}], drug_doses: [{name, dosage, unit, note, fromSchedule}], applied_tools: [{tool_id, tool_name, note}], notes}',
  'check_ins {metric_name, rating 1-10, date_time}',
  'check_in_metrics {name, type: lowerIsBetter|middleIsBest|higherIsBetter, color_value, icon_code_point, sort_order}',
  'conditions {name, start_date, end_date, condition_status: active|resolved, color_value, icon_code_point, notes}',
  'condition_entries {condition_id, entry_date, severity 1-10, phase: onset|worsening|peak|improving, notes, linked_check_in_id}',
  'medication_schedules {medication_name, unit, start_date, end_date, steps: [{doses: [{amount, when: {runtimeType: "clock", hour, minute} or {runtimeType: "partOfDay", part}}], durationDays}], notes}',
  'health_tool_categories {name, description, icon_name, color_hex, sort_order, is_active}',
  'health_tools {name, description, category_id, sort_order, is_active}',
].join('; ');

const tools = [
  {
    name: 'list_symptoms',
    description: 'Every symptom in the health notes with how many entries it has, when it was last noted, and its subsymptoms. Spellings that differ only in case count as one, as in the app.',
    inputSchema: object({ since, until }),
    annotations: { readOnlyHint: true },
    run: (args) => healthRecords.symptoms(args),
  },
  {
    name: 'rename_symptom',
    description: 'Rename a symptom in every note, or merge it into another by giving that one\'s name as `to`. Matches the whole symptom name, ignoring case. Severity, notes, linked condition and subsymptoms stay as they are. Run with dryRun first and check the counts.',
    inputSchema: object({
      from: text('Symptom to rename, e.g. panic.'),
      to: text('Its new name, or the symptom to merge it into, e.g. anxiety.'),
      onlySubsymptom: { type: 'string', description: 'Rename only entries with this subsymptom; "" for entries without one.' },
      toSubsymptom: { type: 'string', description: 'Also give the renamed entries this subsymptom. Omit to keep each entry\'s own.' },
      dryRun: { type: 'boolean', default: false, description: 'Report what would change and write nothing.' },
    }, ['from', 'to']),
    annotations: { idempotentHint: true },
    run: (args) => healthRecords.renameSymptom(args),
  },
  {
    name: 'read_records',
    description: `Read records of one kind, newest first. Shapes: ${recordShapes}.`,
    inputSchema: object({
      table,
      ids: list({ type: 'string' }, 500),
      since,
      until,
      contains: text('Only records with this text anywhere in them, ignoring case.'),
      includeDeleted: { type: 'boolean', default: false },
      limit: { type: 'integer', minimum: 1, maximum: 500, default: 100 },
      offset: { type: 'integer', minimum: 0, default: 0 },
    }, ['table']),
    annotations: { readOnlyHint: true },
    run: (args) => healthRecords.read(args),
  },
  {
    name: 'add_records',
    description: 'Add records, in the shapes read_records describes, without id, created_at or updated_at. Times are local to this Mac. If any record is malformed, none is added.',
    inputSchema: object({ table, records: list(anyFields('The new record.'), 100) }, ['table', 'records']),
    run: (args) => healthRecords.add(args),
  },
  {
    name: 'edit_records',
    description: 'Change fields of existing records. Only the given fields change, but a list such as symptoms_list is replaced whole: read the record first and send the full list back. If any edit is malformed, none is made.',
    inputSchema: object({
      table,
      edits: list(object({ id: text('From read_records.'), changes: anyFields('Only the fields to change.') }, ['id', 'changes']), 500),
    }, ['table', 'edits']),
    annotations: { idempotentHint: true },
    run: (args) => healthRecords.edit(args),
  },
  {
    name: 'delete_records',
    description: 'Delete records, only when the person asked. Deleting a condition or a check-in also deletes its condition_entries, and deleting a tool category deletes its tools, as in the app.',
    inputSchema: object({ table, ids: list({ type: 'string' }, 100) }, ['table', 'ids']),
    annotations: { destructiveHint: true },
    run: (args) => healthRecords.delete(args),
  },
  {
    name: 'list_changes',
    description: 'Changes made through this server, newest first, with the changeId undo_change takes.',
    inputSchema: object({ limit: { type: 'integer', minimum: 1, maximum: 200, default: 20 } }),
    annotations: { readOnlyHint: true },
    run: async (args) => healthRecords.changes(args),
  },
  {
    name: 'undo_change',
    description: 'Put back every record a change wrote. Records edited since then, on the phone or here, are left alone and listed in notUndone.',
    inputSchema: object({ changeId: text('From list_changes or the change\'s own result.') }, ['changeId']),
    run: (args) => healthRecords.undo(args),
  },
];

runStdioMcpServer({
  serverName: 'health',
  version: '1.0.0',
  instructions: 'Reads and changes the person\'s own Health app records. Change only what the person asked for. ' +
    'Changes reach the phone the next time the app syncs, and each can be undone with undo_change.',
  tools: tools.map((tool) => ({
    ...tool,
    run: async (args) => ({ content: [{ type: 'text', text: JSON.stringify(await tool.run(args), null, 1) }] }),
  })),
});
