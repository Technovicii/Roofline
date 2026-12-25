import unittest
from check_windows_release_paths import verify_windows_paths


class WindowsReleasePathsTest(unittest.TestCase):
    def test_preserve_valid_names_and_relative_length(self):
        names = ["Roofline.exe", "source/assets/观景/两扇门.blend", "source/assets/观景/配色.🟢"]
        length, name = verify_windows_paths(names)
        self.assertEqual(name, names[1])
        self.assertEqual(length, len(names[1]))

    def test_reject_windows_collisions_and_path_escape(self):
        for names in (("A/x", "a/y"), ("a", "a/x"), ("é.txt", "e\u0301.txt"), ("../escape",),
                      ("x/COM¹.txt",), ("x/NUL .gd",), ("x/foo. ",), ("x/f:x",), ("x//y",),
                      ("x/" + "🟢"*128,)):
            with self.subTest(names=names), self.assertRaises(ValueError):
                verify_windows_paths(names)
