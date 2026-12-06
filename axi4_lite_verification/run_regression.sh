
#!/bin/bash

set -uo pipefail

echo "=========================================="
echo "       AXI4-LITE REGRESSION SUITE"
echo "=========================================="

# Create a unique directory for this regression run
mkdir -p logs

run_dir="logs/regression_$(date +%Y%m%d_%H%M%S)"
mkdir -p "$run_dir"

# Save all terminal output to a consolidated log
exec > >(tee "$run_dir/regression.log") 2>&1

echo "[INFO] Regression logs: $run_dir"

# Initialize summary report
{
    echo "AXI4-LITE REGRESSION SUMMARY"
    echo "Date: $(date)"
    echo "=========================================="
    echo ""
} > "$run_dir/summary.txt"

# ==========================================
# PART 1: COMPILE CLASS-BASED TESTBENCH
# ==========================================

echo ""
echo "=========================================="
echo " COMPILING CLASS-BASED TESTBENCH"
echo "=========================================="

if verilator --binary --timing -Wall -I. \
    --top-module tb_axi_driver \
    tb_systemverilog/tests/tb_axi_driver.sv \
    > "$run_dir/compile.log" 2>&1; then

    cat "$run_dir/compile.log"
    echo "[PASS] Verilator compilation successful"

else
    cat "$run_dir/compile.log"
    echo "[FAIL] Verilator compilation failed"
    echo "Compilation: FAIL" >> "$run_dir/summary.txt"
    exit 1
fi

# ==========================================
# PART 2: RUN CLASS-BASED TESTS
# ==========================================

tests=(
    WRITE
    READ
    SEQUENCE
    RANDOM
    STROBE
    BACKPRESSURE
    RESET
    RANDOM_BACKPRESSURE
    BOUNDARY
    RANDOM_STROBE
    CONCURRENT
    CONCURRENT_RESET
    CHANNEL_ORDER
    WRITE_STRESS
    RANDOM_STRESS
    BACKPRESSURE_STRESS
    RESET_STRESS
    RANDOM_STROBE_STRESS
    CONCURRENT_STRESS
)

pass_count=0
fail_count=0

for test in "${tests[@]}"; do

    echo ""
    echo "------------------------------------------"
    echo "RUNNING TEST: $test"
    echo "------------------------------------------"

    test_log="$run_dir/${test}.log"
    coverage_file="$run_dir/${test}.coverage.csv"

    if ./obj_dir/Vtb_axi_driver \
        +TEST="$test" \
        +COVERAGE_FILE="$coverage_file" \
        > "$test_log" 2>&1; then

        cat "$test_log"
        echo "[PASS] $test"

        echo "$test : PASS" >> "$run_dir/summary.txt"
        ((pass_count+=1))

    else

        cat "$test_log"
        echo "[FAIL] $test"

        echo "$test : FAIL" >> "$run_dir/summary.txt"
        ((fail_count+=1))

    fi

done

echo ""
echo "=========================================="
echo "       CLASS-BASED REGRESSION"
echo "=========================================="

echo "Total Tests : ${#tests[@]}"
echo "Passed      : $pass_count"
echo "Failed      : $fail_count"

{
    echo ""
    echo "CLASS-BASED REGRESSION"
    echo "Total Tests : ${#tests[@]}"
    echo "Passed      : $pass_count"
    echo "Failed      : $fail_count"
} >> "$run_dir/summary.txt"

# ==========================================
# PART 3: FUNCTIONAL COVERAGE AGGREGATION
# ==========================================

echo ""
echo "=========================================="
echo "       FUNCTIONAL COVERAGE ANALYSIS"
echo "=========================================="

coverage_status=0

if python3 scripts/coverage/aggregate_coverage.py "$run_dir"; then
    echo "[PASS] Coverage aggregation successful"
    echo "Coverage Result: PASS" >> "$run_dir/summary.txt"
else
    echo "[FAIL] Coverage aggregation failed or incomplete"
    echo "Coverage Result: FAIL" >> "$run_dir/summary.txt"
    coverage_status=1
fi

# ==========================================
# PART 4: COMPILE PROTOCOL CHECKER
# ==========================================

echo ""
echo "=========================================="
echo "       PROTOCOL CHECKER COMPILATION"
echo "=========================================="

protocol_pass_count=0
protocol_fail_count=0
protocol_run_count=0
protocol_compile_status=0

if iverilog -g2012 -I. \
    -s tb_protocol_checker \
    -o "$run_dir/tb_protocol_checker.vvp" \
    tb_systemverilog/tests/tb_protocol_checker.sv \
    > "$run_dir/protocol_compile.log" 2>&1; then

    cat "$run_dir/protocol_compile.log"
    echo "[PASS] Protocol checker compilation successful"

else

    cat "$run_dir/protocol_compile.log"
    echo "[FAIL] Protocol checker compilation failed"
    protocol_compile_status=1

fi

# ==========================================
# PART 5: RUN 20 NEGATIVE PROTOCOL TESTS
# ==========================================

if [ "$protocol_compile_status" -eq 0 ]; then

    echo ""
    echo "=========================================="
    echo "       NEGATIVE PROTOCOL TESTS"
    echo "=========================================="

    for test in {1..20}; do

        echo ""
        echo "------------------------------------------"
        echo "PROTOCOL NEGATIVE TEST: $test"
        echo "------------------------------------------"

        test_log="$run_dir/PROTOCOL_NEGATIVE_${test}.log"

        if vvp "$run_dir/tb_protocol_checker.vvp" \
            +TEST="$test" > "$test_log" 2>&1; then

            # Negative tests must terminate with an error.
            echo "[FAIL] Test $test: Expected protocol error was not detected"
            cat "$test_log"
            echo "PROTOCOL_NEGATIVE_$test : FAIL" >> "$run_dir/summary.txt"
            ((protocol_fail_count+=1))

        else

            # A nonzero exit is expected only if the checker
            # printed its protocol error message.
            if grep -Fq "[PROTOCOL ERROR]" "$test_log"; then

                cat "$test_log"
                echo "[PASS] Protocol negative test $test"

                echo "PROTOCOL_NEGATIVE_$test : PASS" >> "$run_dir/summary.txt"
                ((protocol_pass_count+=1))

            else

                cat "$test_log"
                echo "[FAIL] Test $test: Unexpected simulation failure"

                echo "PROTOCOL_NEGATIVE_$test : FAIL" >> "$run_dir/summary.txt"
                ((protocol_fail_count+=1))

            fi

        fi

        ((protocol_run_count+=1))

    done

    # ==========================================
    # PART 6: RUN 5 POSITIVE PROTOCOL TESTS
    # ==========================================

    echo ""
    echo "=========================================="
    echo "       POSITIVE PROTOCOL TESTS"
    echo "=========================================="

    for test in {21..25}; do

        echo ""
        echo "------------------------------------------"
        echo "PROTOCOL POSITIVE TEST: $test"
        echo "------------------------------------------"

        test_log="$run_dir/PROTOCOL_POSITIVE_${test}.log"

        if vvp "$run_dir/tb_protocol_checker.vvp" \
            +TEST="$test" > "$test_log" 2>&1; then

            if grep -Fq "[PASS] Legal backpressure handled without protocol error" "$test_log"; then

                cat "$test_log"
                echo "[PASS] Protocol positive test $test"

                echo "PROTOCOL_POSITIVE_$test : PASS" >> "$run_dir/summary.txt"
                ((protocol_pass_count+=1))

            else

                cat "$test_log"
                echo "[FAIL] Test $test: Expected PASS message missing"

                echo "PROTOCOL_POSITIVE_$test : FAIL" >> "$run_dir/summary.txt"
                ((protocol_fail_count+=1))

            fi

        else

            cat "$test_log"
            echo "[FAIL] Protocol positive test $test"

            echo "PROTOCOL_POSITIVE_$test : FAIL" >> "$run_dir/summary.txt"
            ((protocol_fail_count+=1))

        fi

        ((protocol_run_count+=1))

    done

fi

# ==========================================
# PART 7: PROTOCOL CHECKER SUMMARY
# ==========================================

echo ""
echo "=========================================="
echo "       PROTOCOL CHECKER SUMMARY"
echo "=========================================="

echo "Total Tests : 25"
echo "Executed    : $protocol_run_count"
echo "Passed      : $protocol_pass_count"
echo "Failed      : $protocol_fail_count"

protocol_status=0

if [ "$protocol_compile_status" -ne 0 ] ||
   [ "$protocol_run_count" -ne 25 ] ||
   [ "$protocol_fail_count" -ne 0 ]; then
    protocol_status=1
fi

{
    echo ""
    echo "PROTOCOL CHECKER SUMMARY"
    echo "Total Tests : 25"
    echo "Executed    : $protocol_run_count"
    echo "Passed      : $protocol_pass_count"
    echo "Failed      : $protocol_fail_count"

    if [ "$protocol_status" -eq 0 ]; then
        echo "Protocol Checker Result: PASS"
    else
        echo "Protocol Checker Result: FAIL"
    fi
} >> "$run_dir/summary.txt"

# ==========================================
# PART 8: FINAL RESULT
# ==========================================

echo ""
echo "=========================================="
echo "             FINAL RESULT"
echo "=========================================="

if [ "$fail_count" -eq 0 ] &&
   [ "$coverage_status" -eq 0 ] &&
   [ "$protocol_status" -eq 0 ]; then

    echo "[PASS] REGRESSION, COVERAGE AND PROTOCOL CHECKER COMPLETE"
    echo "Final Result: PASS" >> "$run_dir/summary.txt"

else

    echo "[FAIL] REGRESSION SUITE INCOMPLETE"
    echo "Final Result: FAIL" >> "$run_dir/summary.txt"

fi

echo ""
echo "[INFO] Reports saved in: $run_dir"
echo "[INFO] Regression summary: $run_dir/summary.txt"
echo "[INFO] Coverage summary: $run_dir/coverage_summary.txt"
echo "[INFO] Coverage CSV: $run_dir/coverage_summary.csv"
echo "[INFO] Full log: $run_dir/regression.log"

if [ "$fail_count" -eq 0 ] &&
   [ "$coverage_status" -eq 0 ] &&
   [ "$protocol_status" -eq 0 ]; then
    exit 0
else
    exit 1
fi
