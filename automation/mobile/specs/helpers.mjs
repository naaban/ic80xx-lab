import { IC80XX_ROUTES, saveRunState } from './routes.mjs';

export async function runRoutedCase(
  driver,
  moduleName,
  routeKey,
  fn,
  context = {},
) {
  const entry = IC80XX_ROUTES[routeKey];
  const routePath = entry?.path ?? '/';
  if (context.startRoute && context.startRoute !== routeKey && !context.started) {
    return;
  }
  context.started = true;

  console.log(`  -> [${moduleName}:${routeKey}] (${routePath})`);
  try {
    await fn();
    saveRunState({
      status: 'passed_step',
      lastPassedModule: moduleName,
      lastPassedRoute: routeKey,
      lastPath: routePath,
      updatedAt: new Date().toISOString(),
    });
  } catch (err) {
    const screenshotName = `99_failure_${moduleName}_${routeKey}.png`;
    try {
      driver.screenshot(screenshotName);
    } catch (_) {}
    saveRunState({
      status: 'failed',
      failedModule: moduleName,
      failedRoute: routeKey,
      failedPath: routePath,
      screenshot: screenshotName,
      error: err?.message || String(err),
      resumeCommand: 'node mobile/test-ic80xx-mobile-e2e.mjs --skip-install --resume',
      updatedAt: new Date().toISOString(),
    });
    throw Object.assign(
      new Error(`[${moduleName} -> ${routeKey} (${routePath})] ${err?.message || err}`),
      { moduleName, routeKey, routePath },
    );
  }
}
