#!/usr/bin/env python3
"""Generate valid Garmin FIT structured cycling workout files for simulator and device testing."""

from pathlib import Path
import struct
import time

CRC_TABLE = [
    0x0000, 0xCC01, 0xD801, 0x1400, 0xF001, 0x3C00, 0x2800, 0xE401,
    0xA001, 0x6C00, 0x7800, 0xB401, 0x5000, 0x9C01, 0x8801, 0x4400,
]

# FIT base types
TYPE_ENUM = 0
TYPE_STRING = 7
TYPE_UINT16 = 132
TYPE_UINT32 = 134
TYPE_UINT32Z = 140

# Duration types
DUR_TIME = 0
DUR_OPEN = 5
DUR_REPEAT_UNTIL_STEPS_CMPLT = 6

# Target types
TGT_HEART_RATE = 1
TGT_OPEN = 2
TGT_CADENCE = 3
TGT_POWER = 4

# Intensity
INT_ACTIVE = 0
INT_REST = 1
INT_WARMUP = 2
INT_COOLDOWN = 3

FIT_EPOCH_OFFSET = 631065600  # 1989-12-31T00:00:00Z - 1970-01-01T00:00:00Z


def fit_crc(data: bytes) -> int:
    crc = 0
    for byte in data:
        tmp = CRC_TABLE[crc & 0xF]
        crc = (crc >> 4) & 0x0FFF
        crc = crc ^ tmp ^ CRC_TABLE[byte & 0xF]
        tmp = CRC_TABLE[crc & 0xF]
        crc = (crc >> 4) & 0x0FFF
        crc = crc ^ tmp ^ CRC_TABLE[(byte >> 4) & 0xF]
    return crc


def pad_str(text: str, size: int) -> bytes:
    raw = text.encode("utf-8")[: size - 1]
    return raw + b"\x00" * (size - len(raw))


def def_msg(local_num: int, global_num: int, fields: list[tuple[int, int, int]]) -> bytes:
    header = bytes([0x40 | (local_num & 0x0F), 0, 0]) + struct.pack("<HB", global_num, len(fields))
    body = b"".join(struct.pack("<BBB", fnum, fsize, ftype) for fnum, fsize, ftype in fields)
    return header + body


def step_open(name: str, intensity: int, target_type: int = TGT_OPEN, low: int = 0, high: int = 0) -> dict:
    return {
        "name": name,
        "duration_type": DUR_OPEN,
        "duration_value": 0,
        "target_type": target_type,
        "target_value": 0,
        "low": low,
        "high": high,
        "intensity": intensity,
    }


def step_power(seconds: int, low_w: int, high_w: int, intensity: int = INT_ACTIVE, name: str = "") -> dict:
    return {
        "name": name,
        "duration_type": DUR_TIME,
        "duration_value": seconds * 1000,
        "target_type": TGT_POWER,
        "target_value": 0,
        "low": low_w + 1000,
        "high": high_w + 1000,
        "intensity": intensity,
    }


def step_open_power(low_w: int, high_w: int, intensity: int, name: str = "") -> dict:
    return step_open(name, intensity, TGT_POWER, low_w + 1000, high_w + 1000)


def step_hr(seconds: int, low_bpm: int, high_bpm: int, intensity: int = INT_ACTIVE, name: str = "") -> dict:
    return {
        "name": name,
        "duration_type": DUR_TIME,
        "duration_value": seconds * 1000,
        "target_type": TGT_HEART_RATE,
        "target_value": 0,
        "low": low_bpm + 100,
        "high": high_bpm + 100,
        "intensity": intensity,
    }


def step_cadence(seconds: int, low_rpm: int, high_rpm: int, intensity: int = INT_ACTIVE, name: str = "") -> dict:
    return {
        "name": name,
        "duration_type": DUR_TIME,
        "duration_value": seconds * 1000,
        "target_type": TGT_CADENCE,
        "target_value": 0,
        "low": low_rpm,
        "high": high_rpm,
        "intensity": intensity,
    }


def step_repeat(jump_to_index: int, repeat_count: int) -> dict:
    return {
        "name": "",
        "duration_type": DUR_REPEAT_UNTIL_STEPS_CMPLT,
        "duration_value": jump_to_index,
        "target_type": 0,
        "target_value": repeat_count,
        "low": 0,
        "high": 0,
        "intensity": INT_ACTIVE,
    }


def build_workout_fit(name: str, steps: list[dict]) -> bytes:
    fit_ts = max(0, int(time.time()) - FIT_EPOCH_OFFSET)
    chunks: list[bytes] = []

    # 1. file_id (global 0, local 0)
    f0 = [(0, 1, TYPE_ENUM), (1, 2, TYPE_UINT16), (2, 2, TYPE_UINT16), (3, 4, TYPE_UINT32Z), (4, 4, TYPE_UINT32)]
    chunks.append(def_msg(0, 0, f0))
    chunks.append(bytes([0x00]) + struct.pack("<BHHII", 5, 1, 65534, 12345, fit_ts))

    # 2. workout (global 26, local 1)
    f1 = [(4, 1, TYPE_ENUM), (5, 4, TYPE_UINT32Z), (6, 2, TYPE_UINT16), (8, 24, TYPE_STRING)]
    chunks.append(def_msg(1, 26, f1))
    chunks.append(bytes([0x01]) + struct.pack("<BIH24s", 2, 0x00000020, len(steps), pad_str(name, 24)))

    # 3. workout_step (global 27, local 2)
    f2 = [
        (254, 2, TYPE_UINT16),
        (0, 16, TYPE_STRING),
        (1, 1, TYPE_ENUM),
        (2, 4, TYPE_UINT32),
        (3, 1, TYPE_ENUM),
        (4, 4, TYPE_UINT32),
        (5, 4, TYPE_UINT32),
        (6, 4, TYPE_UINT32),
        (7, 1, TYPE_ENUM),
    ]
    chunks.append(def_msg(2, 27, f2))
    for idx, st in enumerate(steps):
        chunks.append(
            bytes([0x02])
            + struct.pack(
                "<H16sBIBIIIB",
                idx,
                pad_str(st["name"], 16),
                st["duration_type"],
                st["duration_value"],
                st["target_type"],
                st["target_value"],
                st["low"],
                st["high"],
                st["intensity"],
            )
        )

    data_bytes = b"".join(chunks)
    header_12 = struct.pack("<BBHI4s", 14, 0x10, 2113, len(data_bytes), b".FIT")
    header_14 = header_12 + struct.pack("<H", fit_crc(header_12))
    full_no_crc = header_14 + data_bytes
    return full_no_crc + struct.pack("<H", fit_crc(full_no_crc))


def verify_fit(path: Path) -> tuple[int, int]:
    raw = path.read_bytes()
    assert len(raw) >= 16, f"{path}: too short"
    hdr_len, _proto, _prof, data_size, magic, hdr_crc = struct.unpack("<BBHI4sH", raw[:14])
    assert hdr_len == 14 and magic == b".FIT", f"{path}: invalid FIT header"
    assert fit_crc(raw[:12]) == hdr_crc, f"{path}: header CRC mismatch"
    assert len(raw) == 14 + data_size + 2, f"{path}: size mismatch"
    expected_crc = struct.unpack("<H", raw[-2:])[0]
    assert fit_crc(raw[:-2]) == expected_crc, f"{path}: file CRC mismatch"
    return len(raw), data_size


def main() -> None:
    out_dir = Path(__file__).resolve().parent.parent / "workouts"
    out_dir.mkdir(parents=True, exist_ok=True)

    # FTP = 270 W reference workouts
    workouts = {
        "vo2max_30_30.fit": (
            "VO2max 3x10 30/30",
            [
                step_open_power(149, 162, INT_WARMUP, "Warmup"),            # 0
                step_power(30, 324, 351, INT_ACTIVE, "105-115rpm"),         # 1
                step_power(30, 135, 162, INT_REST, ""),                     # 2
                step_repeat(1, 10),                                         # 3
                step_power(300, 135, 135, INT_REST, "Rest"),                # 4
                step_power(30, 324, 351, INT_ACTIVE, "105-115rpm"),         # 5
                step_power(30, 135, 162, INT_REST, ""),                     # 6
                step_repeat(5, 10),                                         # 7
                step_power(300, 108, 149, INT_REST, "Z1 Rest"),             # 8
                step_power(30, 324, 351, INT_ACTIVE, "105-115rpm"),         # 9
                step_power(30, 135, 162, INT_REST, ""),                     # 10
                step_repeat(9, 10),                                         # 11
                step_open_power(108, 203, INT_COOLDOWN, "Cooldown"),        # 12
            ],
        ),
        "over_under_4x.fit": (
            "Over-Under 2x4",
            [
                step_open_power(149, 176, INT_WARMUP, "Warmup"),            # 0
                step_power(60, 292, 292, INT_ACTIVE, "Over"),               # 1
                step_power(240, 243, 243, INT_ACTIVE, "Under"),             # 2
                step_repeat(1, 4),                                          # 3
                step_power(300, 135, 135, INT_REST, "Rest"),                # 4
                step_power(60, 292, 292, INT_ACTIVE, "Over"),               # 5
                step_power(240, 243, 243, INT_ACTIVE, "Under"),             # 6
                step_repeat(5, 4),                                          # 7
                step_open_power(108, 203, INT_COOLDOWN, "Cooldown"),        # 8
            ],
        ),
        "single_blocks.fit": (
            "Threshold 10m+20m",
            [
                step_open_power(149, 176, INT_WARMUP, "Warmup"),            # 0
                step_power(600, 257, 270, INT_ACTIVE, "90-95rpm"),          # 1
                step_power(300, 135, 135, INT_REST, "Rest"),                # 2
                step_power(1200, 243, 257, INT_ACTIVE, "90-95rpm"),         # 3
                step_open_power(108, 203, INT_COOLDOWN, "Cooldown"),        # 4
            ],
        ),
        "hr_and_cadence.fit": (
            "Cadence + HR Test",
            [
                step_open_power(149, 176, INT_WARMUP, "Warmup"),            # 0
                step_cadence(60, 110, 120, INT_ACTIVE, "High RPM"),         # 1
                step_cadence(60, 85, 90, INT_ACTIVE, "Normal RPM"),         # 2
                step_repeat(1, 6),                                          # 3
                step_hr(600, 133, 150, INT_COOLDOWN, "Z2 HR"),              # 4
            ],
        ),
    }

    for fname, (wkt_name, steps) in workouts.items():
        path = out_dir / fname
        path.write_bytes(build_workout_fit(wkt_name, steps))
        total_len, data_len = verify_fit(path)
        print(f"OK {path.name}: {len(steps)} steps, {total_len} bytes (data={data_len}), CRC verified")


if __name__ == "__main__":
    main()
