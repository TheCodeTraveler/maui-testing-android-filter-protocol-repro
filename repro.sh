#!/usr/bin/env bash
# usage: ./repro.sh <bug|control|fix>
# Needs a running Android emulator or device. Set DEVICE to its serial if there is more than one.
set -uo pipefail
cd "$(dirname "$0")" || exit
job=${1:?usage: ./repro.sh <bug|control|fix>}
mkdir -p logs
unexpected=0

# run <name> <command>...
run() {
	log="logs/$job-$1.log"
	shift
	"$@" ${DEVICE:+--device "$DEVICE"} "-p:_AndroidRunPath=$host" ${arguments[@]+"${arguments[@]}"} 2>&1 | sed $'s/\033\\[[0-9;]*m//g' > "$log"
	code=${PIPESTATUS[0]}
	echo "$* ${arguments[*]-} => exit code $code"
	grep -aE '(INSTRUMENTATION_(RESULT: (passed|failed|skipped)|CODE)|^Error: |does not support filtered tests|Discovered [0-9]+ tests|Test run summary|^  (error|total|failed|succeeded):)' "$log"
}

# dotnet/android's test host, built from main. The released Android SDK doesn't have this protocol yet.
android_commit=633af902210bf0d321a504bf502e7e6b3c2ba536

build_host() {
	local work
	# Outside this folder, because the project would compile the sources too.
	work=$(mktemp -d) || exit 1
	git clone -q --filter=blob:none --no-checkout https://github.com/dotnet/android "$work/android" &&
		git -C "$work/android" sparse-checkout set src/Microsoft.Android.Run src/Xamarin.Android.Tools.AndroidSdk &&
		git -C "$work/android" checkout -q "$android_commit" &&
		cp host/Host.csproj "$work/" || exit 1
	dotnet build "$work/Host.csproj" -c Release -p:AndroidSource="$work/android" -o "$work/out" > logs/host-build.log 2>&1 ||
		{ tail -n 30 logs/host-build.log; exit 1; }
	host=$work/out/Microsoft.Android.Run.dll
}

# dotnet_test <name> <argument>...
dotnet_test() {
	local name=$1
	shift
	arguments=("$@")
	run "$name" dotnet test -f net11.0-android
}

# expect <description> <command>...
expect() {
	local description=$1
	shift
	if "$@"; then
		echo "  ok: $description"
	else
		echo "  NOT AS EXPECTED: $description"
		tail -n 80 "$log"
		unexpected=1
	fi
}

exited_with() { [ "$code" -eq "$1" ]; }
printed() { grep -aqE -- "$1" "$log"; }

# expect_tests <total>
expect_tests() {
	expect "dotnet test returns 2, for the test that fails" exited_with 2
	expect "$1 ran" printed "^  total: $1"
	expect "one of them failed" printed "^  failed: 1"
}

filter=(--filter FullyQualifiedName~FailsOnPurpose)
build_host

case $job in
	bug)
		dotnet_test filter "${filter[@]}"
		expect "the run stops" exited_with 1
		expect "the host says that the app can't filter" printed "does not support filtered tests"
		dotnet_test list --list-tests
		expect "no test is listed" printed "Discovered 0 tests"
		expect "listing fails with exit code 8" exited_with 8
		;;
	control)
		dotnet_test all
		expect_tests 2
		;;
	fix)
		patch -p1 < fix.patch || exit 1
		dotnet_test filter "${filter[@]}"
		expect_tests 1
		patch -R -p1 < fix.patch
		;;
	*)
		echo "unknown job: $job"
		exit 64
		;;
esac

exit $unexpected
