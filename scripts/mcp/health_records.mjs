// What an agent can do with Health's records. Every write goes through
// #write, which logs it for undo and never overwrites a row that the phone
// edited after it was read here.
import {
  asLocalTimestamp, columnsForChanges, healthTables, newRow, parseTime, readableRecord,
} from './health_tables.mjs';

// CaseInsensitiveNormalizer: how the app decides two symptoms are the same.
const normalized = (name) => name.trim().toLowerCase();
const now = () => asLocalTimestamp(new Date());

export class HealthRecords {
  constructor({ postgrest, changeLog }) {
    this.postgrest = postgrest;
    this.changeLog = changeLog;
  }

  /** `since` and `until` are inclusive; an `until` date covers that whole day. */
  async read({ table, ids, since, until, contains, includeDeleted = false, limit = 100, offset = 0 }) {
    const { timeField } = healthTables[table];
    const isInWindow = this.#timeWindow(since, until);
    const wantedText = contains && normalized(contains);
    const matches = (await this.postgrest.allRows(table))
      .filter((row) => includeDeleted || !row.is_deleted)
      .filter((row) => !ids || ids.includes(row.id))
      .filter((row) => isInWindow(row[timeField]))
      .map((row) => readableRecord(table, row))
      .filter((record) => !wantedText || JSON.stringify(record).toLowerCase().includes(wantedText))
      .sort((left, right) => new Date(right[timeField]) - new Date(left[timeField]));
    return { total: matches.length, offset, records: matches.slice(offset, offset + limit) };
  }

  /** Symptoms with their subsymptoms, grouped the way the app groups them. */
  async symptoms({ since, until }) {
    const isInWindow = this.#timeWindow(since, until);
    const symptomsByName = new Map();
    const newestFirst = (await this.#liveNotes())
      .filter((note) => isInWindow(note.date_time))
      .sort((left, right) => new Date(right.date_time) - new Date(left.date_time));
    for (const note of newestFirst) {
      for (const { major_component: symptomName, minor_component: subsymptomName = '' } of JSON.parse(note.symptoms_list)) {
        const symptom = symptomsByName.get(normalized(symptomName))
          ?? { symptom: symptomName, entries: 0, lastNoted: note.date_time, subsymptoms: new Map() };
        symptomsByName.set(normalized(symptomName), symptom);
        symptom.entries++;
        const subsymptom = symptom.subsymptoms.get(normalized(subsymptomName)) ?? { subsymptom: subsymptomName, entries: 0 };
        symptom.subsymptoms.set(normalized(subsymptomName), subsymptom);
        subsymptom.entries++;
      }
    }
    const mostEntriesFirst = (left, right) => right.entries - left.entries;
    return [...symptomsByName.values()].sort(mostEntriesFirst).map((symptom) => ({
      ...symptom, subsymptoms: [...symptom.subsymptoms.values()].sort(mostEntriesFirst),
    }));
  }

  /**
   * Renames a symptom in every note; merging is renaming to one that exists.
   * Severity, notes, linked condition and, unless `toSubsymptom` is given, the
   * subsymptom of each entry stay as they are. Two entries of one note that
   * become the same symptom are both kept.
   */
  async renameSymptom({ from, to, onlySubsymptom, toSubsymptom, dryRun = false }) {
    // The app hides a symptom entry whose name is empty.
    if (!to?.trim()) throw new Error('to must be a symptom name.');
    const isRenamed = (symptom) =>
      normalized(symptom.major_component) === normalized(from) &&
      (onlySubsymptom === undefined || normalized(symptom.minor_component ?? '') === normalized(onlySubsymptom));
    const entriesBySubsymptom = {};
    const updatedAt = now();
    const rowWrites = (await this.#liveNotes()).flatMap((note) => {
      const symptoms = JSON.parse(note.symptoms_list);
      if (!symptoms.some(isRenamed)) return [];
      const renamedSymptoms = symptoms.map((symptom) => {
        if (!isRenamed(symptom)) return symptom;
        const subsymptom = symptom.minor_component ?? '';
        entriesBySubsymptom[subsymptom] = (entriesBySubsymptom[subsymptom] ?? 0) + 1;
        return {
          ...symptom,
          major_component: to.trim(),
          ...(toSubsymptom === undefined ? {} : { minor_component: toSubsymptom.trim() }),
        };
      });
      return [{
        table: 'health_notes',
        before: note,
        after: { ...note, symptoms_list: JSON.stringify(renamedSymptoms), updated_at: updatedAt },
      }];
    });
    const plan = { from, to, notes: rowWrites.length, entriesBySubsymptom };
    if (dryRun) return { dryRun: true, ...plan };
    return { ...plan, ...await this.#write(`Renamed symptom ${from} to ${to}`, rowWrites) };
  }

  async add({ table, records }) {
    const createdAt = now();
    const rowWrites = records.map((record) => ({ table, before: null, after: newRow(table, record, createdAt) }));
    const outcome = await this.#write(`Added ${records.length} to ${table}`, rowWrites);
    return { ...outcome, records: rowWrites.map(({ after }) => readableRecord(table, after)) };
  }

  async edit({ table, edits }) {
    const rowsById = await this.#liveRowsById(table, edits.map(({ id }) => id));
    const updatedAt = now();
    const rowWrites = edits.map(({ id, changes }) => {
      const before = rowsById.get(id);
      return { table, before, after: { ...before, ...columnsForChanges(table, changes), updated_at: updatedAt } };
    });
    const outcome = await this.#write(`Edited ${edits.length} in ${table}`, rowWrites);
    return { ...outcome, records: rowWrites.map(({ after }) => readableRecord(table, after)) };
  }

  /** Also deletes the rows the app deletes along with these. */
  async delete({ table, ids }) {
    const { deletesWith } = healthTables[table];
    const rows = [...(await this.#liveRowsById(table, ids)).values()];
    const dependents = deletesWith
      ? (await this.postgrest.allRows(deletesWith.table))
        .filter((row) => !row.is_deleted && ids.includes(row[deletesWith.field]))
      : [];
    const updatedAt = now();
    const deletion = (tableName, row) => ({
      table: tableName,
      before: row,
      after: healthTables[tableName].softDeletes ? { ...row, is_deleted: 1, updated_at: updatedAt } : null,
    });
    // Dependents go first: the server refuses to remove a row they point at.
    const outcome = await this.#write(`Deleted ${rows.length} from ${table}`, [
      ...dependents.map((row) => deletion(deletesWith.table, row)),
      ...rows.map((row) => deletion(table, row)),
    ]);
    return { ...outcome, deletedAlongside: deletesWith ? { [deletesWith.table]: dependents.length } : {} };
  }

  changes({ limit = 20 }) {
    return this.changeLog.latest(limit).map(({ changeId, madeAt, summary, rowWrites }) => ({
      changeId, madeAt, summary, rows: rowWrites.length,
    }));
  }

  /** Puts back every row the change wrote, except those edited since. */
  async undo({ changeId }) {
    const { summary, rowWrites } = this.changeLog.read(changeId);
    const currentRows = new Map();
    for (const table of new Set(rowWrites.map((rowWrite) => rowWrite.table))) {
      currentRows.set(table, new Map((await this.postgrest.allRows(table)).map((row) => [row.id, row])));
    }
    const updatedAt = now();
    const editedSince = [];
    // Reversed, so a row is back before the ones that point at it.
    const reversals = rowWrites.toReversed().flatMap(({ table, before, after }) => {
      const id = (before ?? after).id;
      const current = currentRows.get(table).get(id);
      const wasNeverWritten = current?.updated_at === before?.updated_at;
      if (wasNeverWritten) return [];
      if (current?.updated_at !== after?.updated_at) {
        editedSince.push({ table, id });
        return [];
      }
      if (before) return [{ table, before: current ?? null, after: { ...before, updated_at: updatedAt } }];
      return [{
        table,
        before: current,
        after: healthTables[table].softDeletes ? { ...current, is_deleted: 1, updated_at: updatedAt } : null,
      }];
    });
    const outcome = await this.#write(`Undid: ${summary}`, reversals);
    return { ...outcome, notUndone: editedSince };
  }

  /**
   * One row at a time, as the app uploads. Rows edited since they were read are
   * left alone and returned in `changedMeanwhile`; running the tool again picks
   * up their new version.
   */
  async #write(summary, rowWrites) {
    if (rowWrites.length === 0) return { written: 0 };
    const changeId = this.changeLog.record(summary, rowWrites);
    const changedMeanwhile = [];
    let written = 0;
    for (const { table, before, after } of rowWrites) {
      try {
        if (await this.#writeRow(table, before, after)) written++;
        else changedMeanwhile.push({ table, id: before.id });
      } catch (error) {
        throw new Error(`Stopped after ${written} of ${rowWrites.length} rows (undo_change ${changeId} ` +
          `puts those back): ${error.message}`, { cause: error });
      }
    }
    return { changeId, written, ...(changedMeanwhile.length ? { changedMeanwhile } : {}) };
  }

  async #writeRow(table, before, after) {
    if (!before) {
      await this.postgrest.insert(table, after);
      return true;
    }
    if (!after) return this.postgrest.removeIfUnchanged(table, before);
    const changedColumns = Object.fromEntries(
      Object.entries(after).filter(([column, value]) => value !== before[column]));
    return this.postgrest.updateIfUnchanged(table, before, changedColumns);
  }

  async #liveNotes() {
    return (await this.postgrest.allRows('health_notes')).filter((note) => !note.is_deleted);
  }

  async #liveRowsById(table, ids) {
    if (new Set(ids).size !== ids.length) throw new Error('The same id is given twice.');
    const rowsById = new Map((await this.postgrest.allRows(table))
      .filter((row) => !row.is_deleted && ids.includes(row.id))
      .map((row) => [row.id, row]));
    const missing = ids.filter((id) => !rowsById.has(id));
    if (missing.length) throw new Error(`Not in ${table}: ${missing.join(', ')}. Nothing was changed.`);
    return rowsById;
  }

  #timeWindow(since, until) {
    const from = since && parseTime('since', since);
    const to = until && parseTime('until', until);
    if (to && !until.includes('T')) to.setHours(23, 59, 59, 999);
    return (storedTime) => {
      const time = new Date(storedTime);
      return (!from || time >= from) && (!to || time <= to);
    };
  }
}
