import { runRoutedCase } from './helpers.mjs';

export const moduleName = 'settings';

export async function run(driver, context) {
  driver.tap(/^Settings$/i);
  driver.assertVisible(/Appearance/i);

  await runRoutedCase(driver, moduleName, 'settings', async () => {
    driver.tap(/^Dark$/i);
    driver.assertVisible(/Bench Defaults/i);
    driver.screenshot('07_settings_dark.png');
  }, context);

  await runRoutedCase(driver, moduleName, 'feature_flags', async () => {
    driver.tap(/Feature Flags & Config/i, { scroll: true });
    driver.assertVisible(/Chip Family Flags/i);
    driver.assertVisible(/com\.nortons\.a8051microcontroller/i);
    driver.goBack();
  }, context);

  await runRoutedCase(driver, moduleName, 'about', async () => {
    driver.tap(/About & Disclaimer/i, { scroll: true });
    driver.assertVisible(/2\.0\.0\+10001/i);
    driver.goBack();
  }, context);
}
