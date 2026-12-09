#!/usr/bin/env python3
"""Build the entire Digital Duniya marketing kit.

    python3 build.py            # everything
    python3 build.py graphics   # only the WhatsApp images
    python3 build.py docs       # only the PDFs
    python3 build.py editable   # only the docx/xlsx

Everything is generated from brand.py — change the phone number, the prices or the
contact line there and rebuild, and all 12 files agree.
"""
import sys

import build_docs
import build_editable
import build_graphics

TASKS = {
    "graphics": build_graphics.__dict__,
    "docs": build_docs.__dict__,
    "editable": build_editable.__dict__,
}


def main() -> None:
    what = sys.argv[1] if len(sys.argv) > 1 else "all"
    if what in ("all", "graphics"):
        print("graphics (WhatsApp, 1080×1080 + story):")
        for fn in ("post_hello", "post_pain", "post_price", "post_branches", "story"):
            getattr(build_graphics, fn)()
    if what in ("all", "docs"):
        print("\ndocuments (A4 PDF):")
        for fn in ("brochure", "proposal", "price_sheet", "agreement"):
            getattr(build_docs, fn)()
    if what in ("all", "editable"):
        print("\neditable versions:")
        for fn in ("agreement_docx", "proposal_docx", "tracker_xlsx"):
            getattr(build_editable, fn)()
    print("\ndone — files in out/")


if __name__ == "__main__":
    main()
