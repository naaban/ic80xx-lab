import { runRoutedCase } from './helpers.mjs';

export const moduleName = 'lab';

export async function run(driver, context) {
  driver.tap(/^Lab$/i);
  driver.assertVisible(/Interactive Simulators/i);

  await runRoutedCase(driver, moduleName, 'asm_debugger', async () => {
    driver.tap(/ASM Step Debugger/i, { scroll: true });
    driver.assertVisible(/PSW \(0xD0\)/i);
    // Senior EE negative check: clean reset (P2=0xFF) must NOT raise false stepper coil fault
    const hasFalseFault = driver.exists(/Opposing stator coils/i, { timeoutMs: 800 });
    if (hasFalseFault) {
      throw new Error('False stepper coil fault raised on P2=0xFF reset state!');
    }
    driver.tap(/^Run$/i);
    driver.assertVisible(/L9: SJMP|0008|000B/i);
    driver.screenshot('03_asm_debugger.png');

    // Step Back (Undo) verification
    driver.tap(/^Step$/i); // attempt step (halted at SJMP $) — test Bench peripherals
    driver.tap(/^Bench$/i);
    driver.assertVisible(/LEDs & I\/O/i);
    driver.tap(/LCD 16×2/i);
    driver.tap(/Demo Text/i);
    driver.assertVisible(/80xx IC Lab/i);
    driver.tap(/7-Seg/i);
    driver.assertVisible(/Common Anode/i);
    driver.tap(/Keypad/i);
    driver.assertVisible(/Rows: P2\.0–P2\.3/i);
    driver.tap(/Motor/i);
    driver.assertVisible(/Coils:/i);
    driver.tap(/^UART$/i);
    driver.assertVisible(/TX buffer empty|Inject RX/i);

    // Intel HEX + Disassembler round-trip verification
    driver.tap(/^HEX$/i);
    driver.assertVisible(/:00000001FF/i);
    driver.tap(/^Disasm$/i);
    driver.assertVisible(/MOV A, #55H/i);
    driver.goBack();
  }, context);

  await runRoutedCase(driver, moduleName, 'timer_lab', async () => {
    driver.tap(/Timer \/ Counter Lab/i, { scroll: true });
    driver.assertVisible(/TF0 COUNT/i);
    driver.tap(/\+16 MC/i);
    driver.assertVisible(/TF0 COUNT/i);
    driver.goBack();
  }, context);

  await runRoutedCase(driver, moduleName, 'uart_lab', async () => {
    driver.tap(/UART & Baud Lab/i, { scroll: true });
    driver.assertVisible(/0xFD/i);
    driver.assertVisible(/0\.00%/i);
    driver.screenshot('04_uart_lab.png');
    driver.goBack();
  }, context);

  await runRoutedCase(driver, moduleName, 'interrupt_lab', async () => {
    driver.tap(/Interrupt Priority Lab/i, { scroll: true });
    driver.assertVisible(/IE \(0xA8\)/i);
    driver.tap(/^TF0$/i);
    driver.assertVisible(/TF0/i);
    driver.tap(/Test Wrong RET/i);
    driver.assertVisible(/RET does NOT clear/i);
    driver.tap(/Execute RETI/i);
    driver.goBack();
  }, context);

  await runRoutedCase(driver, moduleName, 'bus_timing', async () => {
    driver.tap(/Bus Timing Analyzer/i, { scroll: true });
    driver.assertVisible(/CURSOR: T4/i);
    driver.assertVisible(/ALE=0.*PSEN#=0/i);
    driver.screenshot('05_bus_timing.png');
    driver.goBack();
  }, context);

  await runRoutedCase(driver, moduleName, 'i8085_lab', async () => {
    driver.tap(/8085A Microprocessor Lab/i, { scroll: true });
    driver.assertVisible(/8085A Scenario/i);
    driver.tap(/^Run$/i);
    driver.assertVisible(/HLT/i);
    driver.tap(/INT & I\/O/i);
    driver.assertVisible(/TRAP > 7\.5 > 6\.5 > 5\.5/i);
    driver.tap(/HEX \/ Disasm/i);
    driver.assertVisible(/:00000001FF/i);
    driver.goBack();
  }, context);

  await runRoutedCase(driver, moduleName, 'i8255_lab', async () => {
    driver.tap(/8255A PPI Lab/i, { scroll: true });
    driver.assertVisible(/Control Word Builder/i);
    driver.tap(/Ports A\/B\/C/i);
    driver.assertVisible(/Port A \(A1=0, A0=0\)/i);
    driver.tap(/BSR & Bus/i);
    driver.assertVisible(/Register Decode Table/i);
    driver.goBack();
  }, context);

  await runRoutedCase(driver, moduleName, 'i8253_lab', async () => {
    driver.tap(/8253 \/ 8254 PIT Lab/i, { scroll: true });
    driver.assertVisible(/Control Word Builder/i);
    driver.tap(/Waveforms/i);
    driver.assertVisible(/Modes 0–5 Output Waveforms/i);
    driver.tap(/DIP-24 Pins/i);
    driver.assertVisible(/CLK 0/i);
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
