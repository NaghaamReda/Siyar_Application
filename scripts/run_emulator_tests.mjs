import { execSync } from 'child_process';

const tests = [
  'node test/integration/auth_emulator_test.mjs',
  'node test/integration/firestore_data_layer_test.mjs',
  'node test/integration/admin_security_emulator_test.mjs',
  'node test/integration/migration_emulator_test.mjs',
  'node test/integration/children_learning_security_emulator_test.mjs',
];

console.log('========================================================');
console.log('Executing Firebase Emulator Integration Suites in Order');
console.log('========================================================\n');

for (const testCmd of tests) {
  console.log(`\n>>> Running: ${testCmd}`);
  execSync(testCmd, { stdio: 'inherit' });
}

console.log('\n========================================================');
console.log('All 5 Firebase Emulator Integration Suites Completed Successfully!');
console.log('========================================================');
