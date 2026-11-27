import test from 'node:test';
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
test('environment template contains no credentials',()=>{const env=readFileSync('.env.example','utf8');assert.match(env,/NEXT_PUBLIC_SUPABASE_ANON_KEY=\n/);assert.doesNotMatch(env,/SERVICE_ROLE/);});
