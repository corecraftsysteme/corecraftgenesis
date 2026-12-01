const { test, expect } = require('@playwright/test');
const solutions = [
  {
    path: '/solutions/',
    canonical: 'https://corecraftgenesis.ch/solutions/',
    label: 'Solutions'
  },
  {
    path: '/solutions/automation/',
    canonical: 'https://corecraftgenesis.ch/solutions/automation/',
    label: 'Automation'
  },
  {
    path: '/solutions/business/',
    canonical: 'https://corecraftgenesis.ch/solutions/business/',
    label: 'Business'
  },
  {
    path: '/solutions/developers/',
    canonical: 'https://corecraftgenesis.ch/solutions/developers/',
    label: 'Developers'
  },
  {
    path: '/solutions/infrastructure/',
    canonical: 'https://corecraftgenesis.ch/solutions/infrastructure/',
    label: 'Infrastructure'
  }
];
test.describe('CoreCraft Genesis Solutions', () => {
  for (const solution of solutions) {
    test(`${solution.label}: Seite ist erreichbar und strukturell korrekt`, async ({ page }) => {
      const response = await page.goto(solution.path);
      expect(response).not.toBeNull();
      expect(response.ok()).toBeTruthy();
      await expect(page.locator('html')).toHaveAttribute('lang', 'de');
      await expect(page.locator('h1')).toHaveCount(1);
      await expect(page.locator('h1')).toBeVisible();
      await expect(page.locator('meta[name="description"]'))
        .toHaveAttribute('content', /.+/);
      await expect(page.locator('link[rel="canonical"]'))
        .toHaveAttribute('href', solution.canonical);
      await expect(page.locator('nav[aria-label="Hauptnavigation"]'))
        .toBeVisible();
      await expect(
        page.locator('nav[aria-label="Hauptnavigation"] a[href="/solutions/"]')
      ).toBeVisible();
      await expect(page.locator('main')).toBeVisible();
      await expect(page.locator('footer')).toBeVisible();
    });
  }
  test('Solutions Index verlinkt alle vier Bereiche', async ({ page }) => {
    const response = await page.goto('/solutions/');
    expect(response).not.toBeNull();
    expect(response.ok()).toBeTruthy();
    await expect(
      page.locator('a[href="/solutions/automation/"]')
    ).toBeVisible();
    await expect(
      page.locator('a[href="/solutions/business/"]')
    ).toBeVisible();
    await expect(
      page.locator('a[href="/solutions/developers/"]')
    ).toBeVisible();
    await expect(
      page.locator('a[href="/solutions/infrastructure/"]')
    ).toBeVisible();
  });
  test('Solutions Navigation enthält die Kernbereiche', async ({ page }) => {
    await page.goto('/solutions/');
    const navigation = page.locator(
      'nav[aria-label="Hauptnavigation"]'
    );
    await expect(
      navigation.locator('a[href="/products/"]')
    ).toBeVisible();
    await expect(
      navigation.locator('a[href="/solutions/"]')
    ).toBeVisible();
    await expect(
      navigation.locator('a[href="/docs/"]')
    ).toBeVisible();
    await expect(
      navigation.locator('a[href="/support/"]')
    ).toBeVisible();
    await expect(
      navigation.locator('a[href="/contact/"]')
    ).toBeVisible();
  });
});
