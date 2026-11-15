"""Compile the bundled DBC into a Flutter-friendly catalog (requires cantools)."""
import argparse
import hashlib
import json
from pathlib import Path

import cantools


def compile_catalog(source: Path) -> dict:
    database = cantools.database.load_file(str(source), strict=False)
    return {
        "version": 1,
        "source": source.name,
        "sha256": hashlib.sha256(source.read_bytes()).hexdigest(),
        "messages": [
            {
                "id": message.frame_id,
                "name": message.name,
                "extended": message.is_extended_frame,
                "length": message.length,
                "signals": [
                    {
                        "name": signal.name,
                        "start": signal.start,
                        "length": signal.length,
                        "littleEndian": signal.byte_order == "little_endian",
                        "signed": signal.is_signed,
                        "float": signal.is_float,
                        "scale": signal.scale,
                        "offset": signal.offset,
                        "minimum": signal.minimum,
                        "maximum": signal.maximum,
                        "unit": signal.unit or "",
                        "comment": signal.comment or "",
                        "choices": {str(k): str(v) for k, v in (signal.choices or {}).items()},
                        "invalidValues": [str(k) for k, v in (signal.choices or {}).items()
                                          if any(word in str(v).lower() for word in
                                                 ("invalid", "unavailable", "not available"))],
                        "multiplexer": signal.multiplexer_signal,
                        "multiplexerIds": signal.multiplexer_ids,
                    }
                    for signal in message.signals
                ],
            }
            for message in database.messages
        ],
    }


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("dbc", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    catalog = compile_catalog(args.dbc)
    args.output.parent.mkdir(parents=True, exist_ok=True)
    args.output.write_text(json.dumps(catalog, ensure_ascii=False, separators=(",", ":")), encoding="utf8")
    print(f"{len(catalog['messages'])} messages, "
          f"{sum(len(m['signals']) for m in catalog['messages'])} signals")
