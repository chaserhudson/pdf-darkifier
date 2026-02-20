# PDF Darkifier (macOS)

A small macOS app for scanned-image PDFs (sheet music, photocopies, etc.).
It converts each page to grayscale, increases contrast, and inverts tones so light backgrounds become dark and dark marks become light.

## Run

```bash
swift run
```

## Build A Finder App (.app)

```bash
./scripts/create_app_bundle.sh
```

Then open:

- `dist/PDFDarkifier.app`

## Use

1. Click **Select PDFs** and choose one or more PDF files.
2. Optionally click **Select Output Folder** (otherwise output goes next to each source file).
3. Adjust **Contrast** if needed.
4. Click **Convert**.

Output files are named like:

- `OriginalName_dark.pdf`

## Notes

- Best for scanned/image PDFs rather than text/vector PDFs.
- Conversion preserves page size and processes each page as an image.
