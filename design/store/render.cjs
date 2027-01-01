// Draws the Google Play images from this folder and the logo:
//   docs/store/feature-graphic.png  1024 x 500, no transparency
//   docs/store/icon-512.png         512 x 512, square (Play rounds it)
// and the site's sharing image. Run: node design/store/render.cjs
const { chromium } = require('playwright');
const path = require('path');
const root = path.join(__dirname, '..', '..');
const url = (p) => 'file://' + path.join(root, p);

(async () => {
  const browser = await chromium.launch();
  const page = await browser.newPage({ viewport: { width: 1024, height: 500 } });
  await page.goto(url('design/store/feature.html'));
  await page.evaluate(() => document.fonts.ready);
  await page.screenshot({ path: path.join(root, 'docs/store/feature-graphic.png') });
  await page.screenshot({ path: path.join(root, 'site/media/share.jpg'), type: 'jpeg', quality: 88 });
  await page.setViewportSize({ width: 512, height: 512 });
  await page.goto(url('design/logo/mark-square.svg'));
  await page.screenshot({ path: path.join(root, 'docs/store/icon-512.png') });
  await browser.close();
})();
