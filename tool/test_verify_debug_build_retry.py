import os
from pathlib import Path
import subprocess
import tempfile
import unittest

SCRIPT = Path(__file__).with_name("build_debug_with_retry.sh").resolve()
RATE = ("Could not resolve all artifacts for configuration 'classpath'.\n"
        "Could not GET 'https://repo.maven.apache.org/maven2/example.pom'. "
        "Received status code 429 from server: Too Many Requests\n")

class DebugBuildRetryTests(unittest.TestCase):
    def run_case(self, failure, success_at):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            bin_dir = root / "bin"
            bin_dir.mkdir()
            out = root / "out"
            out.mkdir()
            fake = bin_dir / "flutter"
            fake.write_text('#!/usr/bin/env bash\n'
                'n=$(cat "$COUNTER" 2>/dev/null || echo 0)\n'
                'n=$((n+1)); echo "$n" > "$COUNTER"\n'
                'if [[ "$n" -ge "$SUCCESS_AT" ]]; then exit 0; fi\n'
                'printf "%s" "$FAILURE"; exit 1\n')
            fake.chmod(0o755)
            sleep = bin_dir / "sleep"
            sleep.write_text("#!/usr/bin/env bash\nexit 0\n")
            sleep.chmod(0o755)
            env = dict(os.environ, PATH=str(bin_dir)+os.pathsep+os.environ["PATH"],
                       COUNTER=str(root/"count"), SUCCESS_AT=str(success_at), FAILURE=failure)
            result = subprocess.run(["bash", str(SCRIPT), str(out)], env=env,
                                    capture_output=True, text=True, timeout=10)
            return result.returncode, int((root/"count").read_text()), len(list(out.glob("build-attempt-*.log")))

    def test_rate_limit_recovers(self):
        self.assertEqual(self.run_case(RATE, 2), (0, 2, 2))

    def test_rate_limit_budget_is_bounded(self):
        self.assertEqual(self.run_case(RATE, 99), (1, 3, 3))

    def test_compiler_failure_not_retried(self):
        self.assertEqual(self.run_case("Error: bad type\n", 99), (1, 1, 1))

    def test_ambiguous_failure_not_retried(self):
        self.assertEqual(self.run_case(RATE+"Error: bad type\n", 99), (1, 1, 1))

    def test_other_http_error_not_retried(self):
        self.assertEqual(self.run_case(RATE.replace("429", "403"), 99), (1, 1, 1))
