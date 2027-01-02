#!/usr/bin/env node
// Prints the line for Workouts' .env that lets it read Health's tables and write
// none, signed with Health's own POWERSYNC_JWT_SECRET. Sign a new one after that
// secret changes.
//
//   node scripts/sign_read_only_token_for_workouts.mjs >> ../workouts/.env
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { signReadOnlyToken } from '../../ethan_sync/scripts/sync_token.mjs';
import { healthJwtSecret } from './mcp/health_postgrest.mjs';

const secret = healthJwtSecret(join(dirname(fileURLToPath(import.meta.url)), '..'));
console.log(`HEALTH_READ_ONLY_TOKEN=${signReadOnlyToken({ secret, appName: 'health', heldBy: 'workouts' })}`);
