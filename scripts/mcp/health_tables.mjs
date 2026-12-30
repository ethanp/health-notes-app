// What each Health table holds, and what a value must look like for the app to
// read it back. The app decodes every row of a table at once, so one malformed
// row would hide all of them: nothing is written that these checks refuse.
// The shapes mirror lib/models/ (fromJson) and lib/services/*_dao.dart.
import { randomUUID } from 'node:crypto';

const fail = (path, expected) => { throw new Error(`${path} must be ${expected}.`); };

const text = (path, value) => (typeof value === 'string' ? value : fail(path, 'text'));
const filledText = (path, value) => (text(path, value).trim() ? value.trim() : fail(path, 'non-empty text'));
const nullable = (check) => (path, value) => (value === null ? null : check(path, value));
const integer = (minimum, maximum) => (path, value) =>
  Number.isInteger(value) && value >= minimum && value <= maximum
    ? value : fail(path, `a whole number from ${minimum} to ${maximum}`);
const positiveNumber = (path, value) =>
  (Number.isFinite(value) && value > 0 ? value : fail(path, 'a number above 0'));
const oneOf = (...choices) => (path, value) =>
  (choices.includes(value) ? value : fail(path, `one of ${choices.join(', ')}`));
const flag = (path, value) => (typeof value === 'boolean' ? Number(value) : fail(path, 'true or false'));

/** Fields without a default are required; a field not listed is refused. */
const object = (fields) => (path, value) => {
  if (value === null || typeof value !== 'object' || Array.isArray(value)) fail(path, 'an object');
  for (const name of Object.keys(value)) {
    if (!(name in fields)) throw new Error(`${path}.${name} is not a field. Fields: ${Object.keys(fields).join(', ')}.`);
  }
  return Object.fromEntries(Object.entries(fields).map(([name, { check, ifMissing }]) => {
    if (value[name] !== undefined) return [name, check(`${path}.${name}`, value[name])];
    if (ifMissing === undefined) throw new Error(`${path}.${name} is required.`);
    return [name, typeof ifMissing === 'function' ? ifMissing() : ifMissing];
  }));
};
const listOf = (check) => (path, value) =>
  (Array.isArray(value) ? value.map((entry, index) => check(`${path}[${index}]`, entry)) : fail(path, 'a list'));

const twoDigits = (number) => String(number).padStart(2, '0');

/** Wall-clock time without a zone, as Dart's local toIso8601String writes it. */
export function asLocalTimestamp(date) {
  return `${date.getFullYear()}-${twoDigits(date.getMonth() + 1)}-${twoDigits(date.getDate())}` +
    `T${twoDigits(date.getHours())}:${twoDigits(date.getMinutes())}:${twoDigits(date.getSeconds())}` +
    `.${String(date.getMilliseconds()).padStart(3, '0')}`;
}

/** A date alone is local midnight, not JavaScript's UTC midnight. */
export function parseTime(path, value) {
  const isoTime = /^\d{4}-\d{2}-\d{2}(T\d{2}:\d{2}(:\d{2}(\.\d+)?)?(Z|[+-]\d{2}:\d{2})?)?$/;
  const expected = 'a date or time such as 2026-12-26 or 2026-12-26T08:30';
  if (typeof value !== 'string' || !isoTime.test(value)) fail(path, expected);
  const time = new Date(value.includes('T') ? value : `${value}T00:00`);
  const [year, month, day] = value.split('T')[0].split('-').map(Number);
  // JavaScript rolls February 30 over to March instead of refusing it.
  const dayExists = new Date(year, month - 1, day).getDate() === day;
  return Number.isNaN(time.getTime()) || !dayExists ? fail(path, expected) : time;
}
const time = (path, value) => asLocalTimestamp(parseTime(path, value));

const symptom = object({
  major_component: { check: filledText },
  minor_component: { check: text, ifMissing: '' },
  severity_level: { check: integer(1, 10) },
  additional_notes: { check: text, ifMissing: '' },
  // The app stores '' as well as null for no linked condition.
  condition_id: { check: nullable(text), ifMissing: null },
});

const drugDose = object({
  name: { check: filledText },
  dosage: { check: positiveNumber },
  unit: { check: filledText, ifMissing: 'mg' },
  note: { check: text, ifMissing: '' },
  fromSchedule: {
    check: nullable(object({
      scheduleId: { check: filledText },
      scheduledDoseId: { check: filledText },
      whenCaption: { check: text },
    })),
    ifMissing: null,
  },
});

const appliedTool = object({
  tool_id: { check: filledText },
  tool_name: { check: filledText },
  note: { check: text, ifMissing: '' },
});

const clockTime = object({
  runtimeType: { check: oneOf('clock') },
  hour: { check: integer(0, 23) },
  minute: { check: integer(0, 59) },
});
const partOfDay = object({
  runtimeType: { check: oneOf('partOfDay') },
  part: { check: oneOf('morning', 'afternoon', 'evening', 'night') },
});
const scheduleStep = object({
  id: { check: filledText, ifMissing: randomUUID },
  doses: {
    check: listOf(object({
      id: { check: filledText, ifMissing: randomUUID },
      amount: { check: positiveNumber },
      when: { check: (path, value) => (value?.runtimeType === 'partOfDay' ? partOfDay : clockTime)(path, value) },
    })),
  },
  durationDays: { check: nullable(integer(1, 3650)), ifMissing: null },
});

const json = (check, ifMissing) => ({ check, ifMissing, isJson: true });
const sortOrder = { check: integer(0, 100_000), ifMissing: 0 };
const color = { check: integer(0, 0xffffffff) };
const icon = { check: integer(0, 0x10ffff) };

/**
 * `fields` are the columns a caller may set. `timeField` is what since and
 * until compare. `deletesWith` are the rows the app deletes along with one.
 * `softDeletes` false means the app removes the row itself.
 */
export const healthTables = {
  health_notes: {
    timeField: 'date_time', softDeletes: true, hasUser: true,
    fields: {
      date_time: { check: time },
      symptoms_list: json(listOf(symptom), []),
      drug_doses: json(listOf(drugDose), []),
      applied_tools: json(listOf(appliedTool), []),
      notes: { check: text, ifMissing: '' },
    },
  },
  check_ins: {
    timeField: 'date_time', softDeletes: true, hasUser: true,
    deletesWith: { table: 'condition_entries', field: 'linked_check_in_id' },
    fields: {
      metric_name: { check: filledText },
      rating: { check: integer(1, 10) },
      date_time: { check: time },
    },
  },
  check_in_metrics: {
    timeField: 'created_at', softDeletes: true, hasUser: true,
    fields: {
      name: { check: filledText },
      type: { check: oneOf('lowerIsBetter', 'middleIsBest', 'higherIsBetter') },
      color_value: { ...color, ifMissing: 0xff6b73ff },
      icon_code_point: { ...icon, ifMissing: 0xef53 },
      sort_order: sortOrder,
    },
  },
  conditions: {
    timeField: 'start_date', softDeletes: true, hasUser: true,
    deletesWith: { table: 'condition_entries', field: 'condition_id' },
    fields: {
      name: { check: filledText },
      start_date: { check: time },
      end_date: { check: nullable(time), ifMissing: null },
      condition_status: { check: oneOf('active', 'resolved'), ifMissing: 'active' },
      color_value: { ...color, ifMissing: 0xffe57373 },
      icon_code_point: { ...icon, ifMissing: 0xf584 },
      notes: { check: text, ifMissing: '' },
    },
  },
  condition_entries: {
    timeField: 'entry_date', softDeletes: true, hasUser: false,
    fields: {
      condition_id: { check: filledText },
      entry_date: { check: time },
      severity: { check: integer(1, 10) },
      phase: { check: oneOf('onset', 'worsening', 'peak', 'improving'), ifMissing: 'onset' },
      notes: { check: text, ifMissing: '' },
      linked_check_in_id: { check: filledText },
    },
  },
  medication_schedules: {
    timeField: 'start_date', softDeletes: true, hasUser: true,
    fields: {
      medication_name: { check: filledText },
      unit: { check: filledText, ifMissing: 'mg' },
      start_date: { check: time },
      end_date: { check: nullable(time), ifMissing: null },
      steps: json(listOf(scheduleStep), []),
      notes: { check: text, ifMissing: '' },
    },
  },
  health_tool_categories: {
    timeField: 'created_at', softDeletes: false, hasUser: false,
    deletesWith: { table: 'health_tools', field: 'category_id' },
    fields: {
      name: { check: filledText },
      description: { check: text },
      icon_name: { check: text, ifMissing: '' },
      color_hex: { check: (path, value) => (/^#[0-9a-f]{6}$/i.test(value) ? value : fail(path, 'a color such as #007AFF')), ifMissing: '#007AFF' },
      sort_order: sortOrder,
      is_active: { check: flag, ifMissing: 1 },
    },
  },
  health_tools: {
    timeField: 'created_at', softDeletes: false, hasUser: false,
    fields: {
      name: { check: filledText },
      description: { check: filledText },
      category_id: { check: filledText },
      sort_order: sortOrder,
      is_active: { check: flag, ifMissing: 1 },
    },
  },
};

const asColumn = (field, checkedValue) => (field.isJson ? JSON.stringify(checkedValue) : checkedValue);

/** The columns to write for a partial edit. */
export function columnsForChanges(tableName, changes) {
  const { fields } = healthTables[tableName];
  if (Object.keys(changes).length === 0) throw new Error('changes is empty.');
  return Object.fromEntries(Object.entries(changes).map(([name, value]) => {
    if (!fields[name]) throw new Error(`${tableName}.${name} cannot be set. Fields: ${Object.keys(fields).join(', ')}.`);
    return [name, asColumn(fields[name], fields[name].check(name, value))];
  }));
}

/** A complete new row, with an id and the app's defaults filled in. */
export function newRow(tableName, record, now) {
  const { fields, hasUser, softDeletes } = healthTables[tableName];
  const checkedRecord = object(fields)(tableName, record);
  return {
    id: randomUUID(),
    // AppIdentity.localUserId: every row belongs to the app's one user.
    ...(hasUser ? { user_id: 'local' } : {}),
    ...Object.fromEntries(Object.entries(checkedRecord).map(([name, value]) => [name, asColumn(fields[name], value)])),
    created_at: now,
    updated_at: now,
    ...(softDeletes ? { is_deleted: 0 } : {}),
  };
}

/** A stored row as callers see it: JSON columns decoded, bookkeeping dropped. */
export function readableRecord(tableName, row) {
  const { fields, softDeletes } = healthTables[tableName];
  return {
    id: row.id,
    ...Object.fromEntries(Object.entries(fields).map(([name, field]) => {
      if (field.isJson) return [name, JSON.parse(row[name])];
      return [name, field.check === flag ? row[name] === 1 : row[name]];
    })),
    created_at: row.created_at,
    updated_at: row.updated_at,
    ...(softDeletes && row.is_deleted ? { deleted: true } : {}),
  };
}
