import { runRoutedCase } from './helpers.mjs';

export const moduleName = 'home';

export async function run(driver, context) {
  await runRoutedCase(driver, moduleName, 'home', async () => {
    driver.tap(/^Home$/i);
    driver.scrollToTop();
    driver.assertVisible(/80xx IC Lab/i);
    driver.assertVisible(/Target Device/i);
    driver.assertVisible(/Workbench/i);
    driver.screenshot('01_home.png');
  }, context);
}
