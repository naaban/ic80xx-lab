import { runRoutedCase } from './helpers.mjs';

export const moduleName = 'lab';

export async function run(driver, context) {
  driver.tap(/^Lab$/i);
  driver.assertVisible(/Interactive Simulators/i);

  await runRoutedCase(driver, moduleName, 'asm_debugger', async () => {
    driver.tap(/ASM Step Debugger/i, { scroll: true });
    driver.assertVisible(/PSW \(0xD0\)/i);
    driver.tap(/^Run$/i);
    driver.assertVisible(/L9: SJMP|0008/i);
    driver.screenshot('03_asm_debugger.png');
    driver.tap(/^Bench$/i);
    driver.assertVisible(/LEDs & I\/O/i);
    driver.tap(/LCD 16×2/i);
    driver.tap(/Demo Text/i);
    driver.assertVisible(/IC80XX Lab Ready/i);
    driver.tap(/^HEX$/i);
    driver.assertVisible(/GENERATED INTEL HEX/i);
    driver.tap(/^Disasm$/i);
    driver.assertVisible(/MOV A, #55H/i);
    driver.goBack();
  }, context);

  await runRoutedCase(driver, moduleName, 'timer_lab', async () => {
    driver.tap(/Timer \/ Counter Lab/i, { scroll: true });
    driver.assertVisible(/TF0 COUNT/i);
    driver.tap(/\+16 MC/i);
    driver.assertVisible(/Overflows|TF0 COUNT/i);
    driver.goBack();
  }, context);

  await runRoutedCase(driver, moduleName, 'uart_lab', async () => {
    driver.tap(/UART & Baud Lab/i, { scroll: true });
    driver.assertVisible(/0xFD/i);
    driver.assertVisible(/9600/i);
    driver.screenshot('04_uart_lab.png');
    driver.goBack();
  }, context);

  await runRoutedCase(driver, moduleName, 'interrupt_lab', async () => {
    driver.tap(/Interrupt Priority Lab/i, { scroll: true });
    driver.assertVisible(/IE \(0xA8\)/i);
    driver.tap(/^TF0$/i);
    driver.assertVisible(/TF0/i);
    driver.goBack();
  }, context);

  await runRoutedCase(driver, moduleName, 'bus_timing', async () => {
    driver.tap(/Bus Timing Analyzer/i, { scroll: true });
    driver.assertVisible(/CURSOR: T4/i);
    driver.screenshot('05_bus_timing.png');
    driver.goBack();
  }, context);

  await runRoutedCase(driver, moduleName, 'scenarios', async () => {
    driver.tap(/Scenarios & Faults/i, { scroll: true });
    driver.assertVisible(/Scenarios & Fault Demos/i);
    driver.goBack();
  }, context);

  await runRoutedCase(driver, moduleName, 'saved_experiments', async () => {
    driver.tap(/Saved Experiments/i, { scroll: true });
    driver.assertVisible(/Saved Experiments/i);
    driver.goBack();
  }, context);

  await runRoutedCase(driver, moduleName, 'calculators', async () => {
    driver.tap(/Engineering Calculators/i, { scroll: true });
    driver.assertVisible(/Copy Assembly/i);
    driver.screenshot('06_calculators.png');
    driver.goBack();
  }, context);
}
