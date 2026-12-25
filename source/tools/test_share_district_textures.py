"""Offline unit checks for release-stage sharing; no project files modified."""
from pathlib import Path
import importlib.util
import json
import struct
import tempfile
import unittest

script = Path(__file__).with_name("share_district_textures.py")
spec = importlib.util.spec_from_file_location("share_district_textures", script)
share = importlib.util.module_from_spec(spec)
spec.loader.exec_module(share)


def toy_glb(name):
    payload = json.dumps({"asset": {"version": "2.0"}, "images": [{"uri": name}]}).encode("ascii")
    payload += b" " * (-len(payload) % 4)
    return struct.pack("<4sIII4s", b"glTF", 2, 20 + len(payload), len(payload), b"JSON") + payload


class SharedGuardTests(unittest.TestCase):
    def test_source_cannot_be_rewritten(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            (root / "project.godot").write_text("config_version=5", encoding="ascii")
            with self.assertRaisesRegex(ValueError, "live checkout"):
                share.main(root)

    def test_consumer_of_extracted_texture_prevents_sharing(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            texture = root / "model_stone.jpg"
            texture.write_bytes(b"placeholder bytes")
            owner = root / "model.glb"
            owner.write_bytes(toy_glb(texture.name))
            self.assertFalse(share.referenced_elsewhere(root, texture, {owner}))
            second = root / "prop.glb"
            second.write_bytes(toy_glb(texture.name))
            self.assertTrue(share.referenced_elsewhere(root, texture, {owner}))
            second.unlink()
            use = root / "mat.tres"
            use.write_text('[ext_resource path="res://model_stone.jpg" type="Texture2D"]', encoding="ascii")
            self.assertTrue(share.referenced_elsewhere(root, texture, {owner}))

    def test_truncated_manifest_is_not_silently_ignored(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            wrong = root / "prop.glb"
            wrong.write_bytes(toy_glb("overlay.jpg")[:-2])
            with self.assertRaisesRegex(ValueError, "Truncated GLB"):
                share.referenced_elsewhere(root, root / "model_stone.jpg", set())


if __name__ == "__main__":
    unittest.main()
