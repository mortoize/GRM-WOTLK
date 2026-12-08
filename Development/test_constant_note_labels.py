"""Portable actual-module checks for bounded note work and DKP ownership."""
from pathlib import Path
import os
import unittest
import zipfile
from lupa.lua51 import LuaRuntime, lua_type

ROOT = Path(__file__).resolve().parents[1]


def game():
    v = LuaRuntime(encoding=None, unpack_returned_tuples=True)
    v.execute(b'''GRM335={Enabled=true,Modules={}};LabelTables={};LabelCalls=0
      function CreateFrame()return {Hide=function()end,SetScript=function()end}end
      local original=ipairs
      function ipairs(values)
        if #values==13 and values[1]=='net' and values[13]=='h' then
          LabelTables[values]=true;LabelCalls=LabelCalls+1
        end
        return original(values)
      end''')
    archive = os.environ.get('GRM_NOTE_TEST_ARCHIVE')
    for rel in ['Util.lua', 'Modules/OfficerNote.lua']:
        if archive:
            with zipfile.ZipFile(archive) as z:
                raw = z.read('ElvUI_GRM/' + rel)
        else:
            raw = (ROOT / 'Source/ElvUI_GRM' / rel).read_bytes()
        v.execute(raw, name='@Interface/AddOns/ElvUI_GRM/' + rel)
    return v


def plain(value):
    return {k: plain(v) for k, v in value.items()} if lua_type(value) == 'table' else value


class ConstantNoteLabelsTests(unittest.TestCase):
    def test_repeated_parsing_reuses_one_private_label_table_without_skipping_calls(self):
        v = game()
        v.execute(b'''for i=1,256 do
          local p=GRM335.OfficerNote.Parse('needs gear')
          assert(p.kind=='unmanaged' and p.raw=='needs gear')
        end
        UniqueLabels=0;for _ in pairs(LabelTables)do UniqueLabels=UniqueLabels+1 end''')
        self.assertEqual(256, v.globals().LabelCalls)
        self.assertEqual(1, v.globals().UniqueLabels)

    def test_all_thirteen_labels_separators_case_and_boundaries_preserve_raw_payload(self):
        v = game()
        parse = v.globals().GRM335.OfficerNote.Parse
        for label in [b'net', b'dkp', b'total', b'tot', b'spent', b'spt', b'hours', b'hrs', b'n', b't', b'g', b's', b'h']:
            for separator in [b':', b'=', b'-']:
                payload = label.upper() + separator + b'-10'
                raw = b'Alt ' + payload
                self.assertEqual({b'provider': b'QDKP2', b'kind': b'payload', b'prefix': b'Alt',
                                  b'payload': payload, b'raw': raw}, plain(parse(raw)))
        for raw in [b'internet:10', b'spenttime=9', b'net:word', b'needs gear']:
            self.assertEqual({b'kind': b'unmanaged', b'raw': raw}, plain(parse(raw)))
        raw = 'Ált Net:10 Total:20'.encode()
        parsed = plain(parse(raw))
        self.assertEqual('Ált'.encode(), parsed[b'prefix'])
        self.assertEqual(b'Net:10 Total:20', parsed[b'payload'])
        self.assertEqual(raw, parsed[b'raw'])

    def test_empty_relation_balances_and_invalid_notes_have_exact_results(self):
        v = game()
        parse = v.globals().GRM335.OfficerNote.Parse
        cases = [(b'', {b'kind': b'empty', b'raw': b''}),
                 (b'Altname', {b'kind': b'relation', b'name': b'Altname', b'raw': b'Altname'}),
                 (b'N: 123 B: 456 G', {b'provider': b'GuildDKP', b'kind': b'balance', b'net': 123,
                                       b'gross': 456, b'bank': True, b'raw': b'N: 123 B: 456 G'}),
                 (b'N:oops B:9', {b'provider': b'GuildDKP', b'kind': b'invalid', b'raw': b'N:oops B:9'})]
        for raw, expected in cases:
            self.assertEqual(expected, plain(parse(raw)))

    def test_runtime_qdkp_separator_changes_are_fresh_without_result_caching(self):
        v = game()
        parse = v.globals().GRM335.OfficerNote.Parse
        raw = b'Alt Net~10 Total~20'
        for separator, kind in [(b'', b'unmanaged'), (b'~', b'payload'), (b'', b'unmanaged')]:
            v.globals().QDKP2_NOTE_DASH = separator
            result = plain(parse(raw))
            self.assertEqual(raw, result[b'raw'])
            self.assertEqual(kind, result[b'kind'])
            if kind == b'payload':
                self.assertEqual(b'Alt', result[b'prefix'])
                self.assertEqual(b'Net~10 Total~20', result[b'payload'])

    def test_dkp_write_rejections_and_relation_byte_limit_remain_exact(self):
        v = game()
        note = v.globals().GRM335.OfficerNote
        for before, after, expected in [(b'N:10 B:20', b'N:11 B:20', False),
                (b'N:10 B:20', b'N:10 B:20', True),
                (b'Alt Net:10 Total:20', b'Main Net:11 Total:20', False),
                (b'Alt Net:10 Total:20', b'Main Net:10 Total:20', True),
                (b'Net:10 Total:20', b'Main Net:10 Total:20', False)]:
            result = note.CanWrite(before, after)
            self.assertEqual(expected, result[0] if isinstance(result, tuple) else result)
        self.assertEqual(b'Main Net:10 Total:20', note.BuildRelation(b'Alt Net:10 Total:20', b'Main', False))
        self.assertEqual(b'Main', note.BuildRelation(b'needs gear', b'Main', True))
        for current, main, force in [(b'N:10 B:20', b'Main', True),
                (b'needs gear', b'Main', False), (b'Alt Net:10 Total:20', b'Invalid Name', True),
                (b'Alt Net:1234567890 Total:1234567890', b'Longmainname', True)]:
            result = note.BuildRelation(current, main, force)
            self.assertIsInstance(result, tuple)
            self.assertIsNone(result[0])
            self.assertTrue(result[1])


if __name__ == '__main__':
    unittest.main(verbosity=2)
