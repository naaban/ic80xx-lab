import { runRoutedCase } from './helpers.mjs';

export const moduleName = 'learn';

export async function run(driver, context) {
  driver.tap(/^Learn$/i);
  driver.assertVisible(/MCS-51 \/ 8051 Reference/i);

  await runRoutedCase(driver, moduleName, 'pinout_explorer', async () => {
    driver.tap(/DIP-40 Pinout/i, { scroll: true });
    driver.assertVisible(/PIN 39/i);
    driver.screenshot('02_pinout.png');
    driver.goBack();
  }, context);

  await runRoutedCase(driver, moduleName, 'internal_diagram', async () => {
    driver.tap(/Internal Architecture/i, { scroll: true });
    driver.assertVisible(/8-bit ALU/i);
    driver.tap(/PSW \(0xD0\)/i);
    driver.assertVisible(/Auxiliary Carry/i);
    driver.goBack();
  }, context);

  await runRoutedCase(driver, moduleName, 'instruction_ref', async () => {
    driver.tap(/ISA Reference/i, { scroll: true });
    driver.assertVisible(/MCS-51 ISA Reference/i);
    driver.assertVisible(/MOV A, #data/i);
    driver.goBack();
  }, context);

  await runRoutedCase(driver, moduleName, 'modes_guide', async () => {
    driver.tap(/Operating Modes/i, { scroll: true });
    driver.assertVisible(/Harvard Architecture/i);
    driver.goBack();
  }, context);

  await runRoutedCase(driver, moduleName, 'quiz_hub', async () => {
    driver.tap(/Scenario Quiz/i, { scroll: true });
    driver.assertVisible(/Mastery Score/i);
    driver.goBack();
  }, context);
}
