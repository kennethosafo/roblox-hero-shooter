import importlib.util
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch

spec=importlib.util.spec_from_file_location('safe_launch',Path(__file__).resolve().parents[1]/'tools/blender/safe_launch.py')
m=importlib.util.module_from_spec(spec);spec.loader.exec_module(m)

class SafeLaunchTests(unittest.TestCase):
    def setUp(self):
        self.temp=tempfile.TemporaryDirectory();self.binary=Path(self.temp.name)/'Blender'
        self.binary.write_text('#!/bin/sh\nexit 0\n');self.binary.chmod(0o755)
    def tearDown(self):self.temp.cleanup()
    def test_missing_gpu_never_starts_blender(self):
        with patch.object(m,'metal_available',return_value=False),patch.object(m.subprocess,'call') as call:
            self.assertEqual(m.launch(self.binary,[]),3);call.assert_not_called()
    def test_probe_failure_stops_launch(self):
        with patch.object(m,'metal_available',side_effect=OSError('unavailable')),patch.object(m.subprocess,'call') as call:
            self.assertEqual(m.launch(self.binary,[]),2);call.assert_not_called()
    def test_passes_arguments_without_shell(self):
        with patch.object(m,'metal_available',return_value=True),patch.object(m.subprocess,'call',return_value=0) as call:
            self.assertEqual(m.launch(self.binary,['test file.blend']),0)
            call.assert_called_once_with([str(self.binary),'test file.blend'])
    def test_probe_only_does_not_launch(self):
        with patch.object(m,'metal_available',return_value=True),patch.object(m.subprocess,'call') as call:
            self.assertEqual(m.launch(self.binary,[],True),0);call.assert_not_called()

if __name__=='__main__':unittest.main()
