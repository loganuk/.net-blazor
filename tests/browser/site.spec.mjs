import { expect, test } from '@playwright/test';
import AxeBuilder from '@axe-core/playwright';

test.beforeEach(async ({ page }) => {
  await page.goto('/');
  await expect(page.getByRole('heading', { level: 1 })).toContainText('Ship faster.');
  await expect(page.getByRole('heading', { name: 'Ready to ship' })).toBeVisible();
});

test.afterEach(async ({ page }) => {
  expect((await page.pageErrors()).map(error => error.message)).toEqual([]);
  await expect(page.locator('#blazor-error-ui')).toBeHidden();
});

async function scan(page, state) {
  const { violations } = await new AxeBuilder({ page })
    .withTags(['wcag2a', 'wcag2aa', 'wcag21a', 'wcag21aa', 'wcag22aa'])
    .analyze();
  const blocking = [];
  for (const { id, impact, helpUrl, nodes } of violations) {
    const message = `${state}: ${impact} ${id} ${helpUrl}\n` +
      nodes.map(node => `${node.target.join(' ')}: ${node.failureSummary}`).join('\n');
    if (impact === 'serious' || impact === 'critical') blocking.push(message);
    else console.warn(message);
  }
  expect.soft(blocking).toEqual([]);
}

test('the published app loads without horizontal scrolling', async ({ page }) => {
  expect(await page.evaluate(() => document.documentElement.scrollWidth <= innerWidth)).toBe(true);
  await scan(page, 'Homepage');
});

test('a broken release is blocked and recoverable using the keyboard', async ({ page }) => {
  const demo = page.getByRole('region', { name: 'Interactive release example' });
  const change = demo.getByRole('button', { name: 'Try a broken change' });
  await change.focus();
  await page.keyboard.press('Enter');
  await expect(demo.getByRole('status')).toContainText('Release blocked');
  await expect(demo.getByRole('listitem').last()).toContainText('Skipped');
  await expect(demo.getByRole('button', { name: 'Restore label and retry' })).toBeFocused();
  await scan(page, 'Blocked build');
  await page.keyboard.press('Space');
  await expect(demo.getByRole('status')).toContainText('Ready to ship');
});

test('the contrast lab measures custom colours and changes the preview', async ({ page }) => {
  await page.getByRole('link', { name: 'Contrast lab' }).click();
  const colour = page.getByLabel('Background colour');
  await expect(colour).toBeInViewport();
  const result = page.locator('#lab').getByRole('status');
  await page.getByRole('button', { name: 'Try yellow' }).click();
  await expect(result).toContainText('fails AA');
  await expect(page.locator('.example')).toHaveCSS('color', 'rgb(0, 0, 0)');
  await colour.fill('#000000');
  await expect(result).toContainText('21.00:1');
  await expect(result).toContainText('passes AA');
});

test('UAT costs include both groups at a fixed rate across the full staffing range', async ({ page }) => {
  await page.getByRole('link', { name: 'user acceptance testing (UAT)' }).click();
  const estimate = page.locator('#uat-cost');
  const users = estimate.getByRole('slider', { name: 'Business users' });
  const engineers = estimate.getByRole('slider', { name: 'Software engineers' });
  const retest = estimate.getByRole('slider', { name: 'Extra retest minutes each' });
  const costs = estimate.getByRole('status').locator('dd');
  await expect(estimate.getByRole('slider')).toHaveCount(4);
  await expect(estimate.getByText(/£45 per person per hour/)).toBeVisible();
  await expect(costs).toHaveText(['£630', '£315', '£945']);
  await users.press('End');
  await engineers.press('End');
  await expect(users).toHaveValue('30');
  await expect(engineers).toHaveValue('10');
  await expect(costs).toHaveText(['£3,600', '£1,800', '£5,400']);
  await users.press('Home');
  await engineers.press('Home');
  await expect(users).toHaveValue('1');
  await expect(engineers).toHaveValue('1');
  await retest.press('Home');
  await expect(costs).toHaveText(['£180', '£0', '£180']);
  await retest.press('ArrowRight');
  await expect(costs).toHaveText(['£180', '£22.50', '£202.50']);
});

test('section links and FAQ work with the keyboard', async ({ page }) => {
  await page.getByRole('link', { name: 'How we ship this site' }).press('Enter');
  const delivery = page.getByRole('region', { name: 'How we ship this site' });
  await expect(delivery.getByRole('heading')).toBeInViewport();
  await expect(delivery.getByRole('link', { name: 'View pipeline runs' })).toHaveAttribute('href', 'https://github.com/loganuk/.net-blazor/actions');
  await expect(delivery.getByRole('link', { name: 'View source code' })).toHaveAttribute('href', 'https://github.com/loganuk/.net-blazor');
  await page.getByRole('link', { name: 'See what a bug can cost' }).click();
  await expect(page.locator('#cost h2')).toBeInViewport();
  const example = page.locator('.cost summary');
  await example.press('Enter');
  await expect(page.getByText('idempotency')).toBeVisible();
  const question = page.locator('#questions summary').first();
  await question.press('Enter');
  await expect(page.getByText(/Pick the journey/)).toBeVisible();
  await scan(page, 'Expanded FAQ');
  await question.press('Enter');
  await expect(page.getByText(/Pick the journey/)).toBeHidden();
  await page.getByRole('link', { name: 'Back to top' }).click();
  await expect(page.locator('header')).toBeInViewport();
});
