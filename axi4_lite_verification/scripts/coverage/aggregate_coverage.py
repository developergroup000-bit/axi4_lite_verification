
#!/usr/bin/env python3

import argparse
import csv
import sys
from pathlib import Path

EXPECTED_TESTS = [
    "WRITE",
    "READ",
    "SEQUENCE",
    "RANDOM",
    "STROBE",
    "BACKPRESSURE",
    "RESET",
    "RANDOM_BACKPRESSURE",
    "BOUNDARY",
    "RANDOM_STROBE",
    "CONCURRENT",
    "CONCURRENT_RESET",
    "CHANNEL_ORDER",
    "WRITE_STRESS",
    "RANDOM_STRESS",
    "BACKPRESSURE_STRESS",
    "RESET_STRESS",
    "RANDOM_STROBE_STRESS",
    "CONCURRENT_STRESS",
]


def read_coverage_file(path):
    coverage = {}

    with path.open("r", newline="") as file:
        reader = csv.reader(file)

        for row in reader:
            if len(row) != 2:
                raise ValueError(f"Invalid CSV row in {path}: {row}")

            key = row[0].strip()
            value = int(row[1].strip())

            if key in coverage:
                raise ValueError(f"Duplicate coverage key: {key} in {path}")

            coverage[key] = value

    return coverage


def main():
    parser = argparse.ArgumentParser(
        description="Aggregate AXI4-Lite regression coverage"
    )
    parser.add_argument("regression_dir", help="Regression log directory")
    args = parser.parse_args()

    regression_dir = Path(args.regression_dir)

    if not regression_dir.is_dir():
        sys.exit(f"ERROR: Directory not found: {regression_dir}")

    all_coverage = {}
    test_counts = {}
    reference_keys = None
    missing_files = []

    # Read all expected test coverage files.
    for test in EXPECTED_TESTS:
        path = regression_dir / f"{test}.coverage.csv"

        if not path.is_file():
            missing_files.append(path.name)
            continue

        coverage = read_coverage_file(path)

        if reference_keys is None:
            reference_keys = set(coverage)
        elif set(coverage) != reference_keys:
            sys.exit(f"ERROR: Coverage schema mismatch in {path.name}")

        for key, value in coverage.items():
            all_coverage[key] = all_coverage.get(key, 0) + value

        test_counts[test] = (
            coverage["read_count"] + coverage["write_count"]
        )

    if missing_files:
        print("[FAIL] Missing coverage files:")
        for filename in missing_files:
            print(f"  - {filename}")
        sys.exit(1)

    # Coverage bin checks.
    bins = {}

    def add_bin(name, key):
        bins[name] = all_coverage.get(key, 0) > 0

    # Operation coverage.
    add_bin("READ operation", "read_count")
    add_bin("WRITE operation", "write_count")

    # Address coverage.
    address_keys = {
        "valid": "valid_addr_count",
        "unaligned": "unaligned_addr_count",
        "out_of_range": "out_of_range_count",
    }

    for category, key in address_keys.items():
        add_bin(f"Address: {category}", key)

    # Operation x address cross coverage.
    for operation in ("read", "write"):
        for category in ("valid", "unaligned", "out_of_range"):
            add_bin(
                f"{operation.upper()} x {category}",
                f"{operation}_{category}_count"
            )

    # WSTRB category coverage.
    for category in ("full", "zero", "partial"):
        add_bin(
            f"{category.capitalize()} WSTRB",
            f"{category}_strobe_count"
        )

    # All 16 WSTRB values.
    for strobe in range(16):
        add_bin(
            f"WSTRB {strobe:04b}",
            f"strobe_{strobe}"
        )

    # All four byte lanes.
    for lane in range(4):
        add_bin(
            f"Byte lane {lane}",
            f"byte_lane_{lane}"
        )

    # Only active WSTRB x lane combinations are required.
    for strobe in range(16):
        for lane in range(4):
            if (strobe >> lane) & 1:
                add_bin(
                    f"WSTRB {strobe:04b} x lane {lane}",
                    f"strobe_lane_{strobe}_{lane}"
                )

    # Response coverage:
    # 0 = OKAY, 1 = EXOKAY, 2 = SLVERR, 3 = DECERR.
    for operation in ("read", "write"):
        for response, label in ((0, "OKAY"), (2, "SLVERR")):
            add_bin(
                f"{operation.upper()} response {label}",
                f"{operation}_resp_{response}"
            )

    total_bins = len(bins)
    covered_bins = sum(bins.values())
    missing_bins = [
        name for name, covered in bins.items() if not covered
    ]

    total_transactions = (
        all_coverage.get("read_count", 0)
        + all_coverage.get("write_count", 0)
    )

    # Generate text report.
    report_path = regression_dir / "coverage_summary.txt"

    with report_path.open("w") as report:
        report.write("AXI4-Lite REGRESSION COVERAGE SUMMARY\n")
        report.write("=" * 45 + "\n\n")

        report.write(f"Tests aggregated: {len(test_counts)}/19\n")
        report.write(f"Total transactions: {total_transactions}\n")
        report.write(
            f"Coverage bins: {covered_bins}/{total_bins}\n"
        )
        report.write(
            f"Coverage percentage: "
            f"{covered_bins / total_bins * 100:.2f}%\n\n"
        )

        report.write("PER-TEST TRANSACTION COUNTS\n")
        report.write("-" * 35 + "\n")

        for test, count in test_counts.items():
            report.write(f"{test:<25} {count}\n")

        report.write("\nUNCOVERED BINS\n")
        report.write("-" * 35 + "\n")

        if missing_bins:
            for name in missing_bins:
                report.write(f"[MISS] {name}\n")
        else:
            report.write("None\n")

        report.write("\nFINAL STATUS\n")
        report.write("-" * 35 + "\n")

        if not missing_bins:
            report.write("[PASS] COVERAGE COMPLETE\n")
        else:
            report.write("[FAIL] COVERAGE INCOMPLETE\n")

    # Export aggregated counters.
    aggregate_path = regression_dir / "coverage_summary.csv"

    with aggregate_path.open("w", newline="") as file:
        writer = csv.writer(file)
        writer.writerow(["coverage_item", "hit_count"])

        for key in sorted(all_coverage):
            writer.writerow([key, all_coverage[key]])

    # Print summary.
    print("\nAXI4-Lite REGRESSION COVERAGE")
    print("=" * 40)
    print(f"Tests aggregated : {len(test_counts)}/19")
    print(f"Total transactions: {total_transactions}")
    print(f"Coverage bins    : {covered_bins}/{total_bins}")
    print(
        f"Coverage         : "
        f"{covered_bins / total_bins * 100:.2f}%"
    )

    if missing_bins:
        print("\nUncovered bins:")
        for name in missing_bins:
            print(f"  [MISS] {name}")

        print("\n[FAIL] COVERAGE INCOMPLETE")
    else:
        print("\n[PASS] COVERAGE COMPLETE")

    print(f"\nReport: {report_path}")
    print(f"CSV   : {aggregate_path}")

    if missing_bins:
        sys.exit(1)


if __name__ == "__main__":
    main()
