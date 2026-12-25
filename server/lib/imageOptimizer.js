import sharp from 'sharp';

/**
 * Optimizes an uploaded raster image buffer (PNG/JPEG/WebP) into a resized,
 * compressed WebP image using sharp. Falls back to the original buffer if
 * optimization fails or input is unsupported.
 */
export async function optimizeImageBuffer(buffer, { maxWidth = 800, maxHeight = 800, quality = 82 } = {}) {
  if (!Buffer.isBuffer(buffer) || buffer.length === 0) {
    return { buffer, extension: 'png', contentType: 'image/png', optimized: false };
  }
  try {
    const out = await sharp(buffer, { failOn: 'none' })
      .rotate()
      .resize({ width: maxWidth, height: maxHeight, fit: 'inside', withoutEnlargement: true })
      .webp({ quality })
      .toBuffer();
    return { buffer: out, extension: 'webp', contentType: 'image/webp', optimized: true };
  } catch {
    return { buffer, extension: 'png', contentType: 'image/png', optimized: false };
  }
}
