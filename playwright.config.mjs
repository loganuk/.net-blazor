import { defineConfig, devices } from '@playwright/test';

const baseURL = 'http://127.0.0.1:4273';

export default defineConfig({
  testDir: 'tests/browser',
  forbidOnly: !!process.env.CI,
  workers: process.env.CI ? 1 : undefined,
  outputDir: 'artifacts/reports/traces',
  reporter: [
    ['list'],
    ['html', { open: 'never', outputFolder: 'artifacts/reports/playwright' }],
    ['junit', { outputFile: 'artifacts/reports/browser.xml' }],
  ],
  webServer: { command: 'npm run serve', url: baseURL, reuseExistingServer: false },
  use: { baseURL, screenshot: 'only-on-failure', trace: 'retain-on-failure' },
  projects: [
    { name: 'desktop', use: devices['Desktop Chrome'] },
    { name: 'mobile', use: devices['Pixel 7'] },
    { name: 'firefox', use: devices['Desktop Firefox'] },
    { name: 'webkit', use: devices['Desktop Safari'] },
  ],
});
