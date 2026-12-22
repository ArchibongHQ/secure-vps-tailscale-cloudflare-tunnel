# Website source

`index.html` is the picture-first guide website in one self-contained file. It carries the house picture, the three-doors picker, the tunnel and bouncer pictures, the port map, and cards for all seventeen chapters. The chapters in `docs/` stay the source of truth for the full text. This page is the short front door to them.

The file in this folder matches the reviewed website copy exactly. If the two ever differ, that difference is a defect to fix, not a version to keep.

The public home is [https://secure-vps-guide.pages.dev/](https://secure-vps-guide.pages.dev/) on Cloudflare Pages, serving the exact merged `index.html` bytes from this folder. Corrections land in this repository first, then the public copy is redeployed from the merged source. You can also open `index.html` in a browser to review it locally.

The page loads fonts from Google Fonts when online and falls back to system fonts offline. It sets no cookies, runs no analytics, and sends no data anywhere. Chapter and download links point at this repository and its releases.
