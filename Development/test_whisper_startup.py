"""Client load-entry contract: Bindings is implicit; executable bridge stays reachable."""
import json
from pathlib import Path
import tempfile
import unittest
import xml.etree.ElementTree as ET
from publication import payloads, load_config
from test_whisper_catalog import runtime, source, ROOT

class WhisperStartupTests(unittest.TestCase):
    def test_toc_preserves_implicit_bindings_and_reaches_registered_bridge(self):
        entries=[x.strip().replace('\\','/')for x in source('ElvUI_GRM.toc').splitlines()if x.strip()and not x.startswith('#')]
        self.assertNotIn('Bindings.xml',entries)
        binding=ET.fromstring(source('Bindings.xml'))
        self.assertEqual('Bindings',binding.tag.rsplit('}',1)[-1])
        self.assertEqual({'GRM335_PERSONAL','GRM335_TOGGLE'},{x.attrib['name']for x in binding})
        actions=' '.join(x.text or ''for x in binding)
        self.assertIn('GRM335.OpenPersonal()',actions)
        self.assertIn('GRM335.UI.Toggle()',actions)
        # Native domain prerequisites come from the owned fixture; replay the real
        # TOC suffix rather than explicitly force-loading a skipped provider.
        v=runtime();v.execute('W.providers.grm=nil;GRM335.WhisperProvider=nil')
        start=entries.index('Libs/LibMortoizeWhisper-1.0/LibMortoizeWhisper-1.0.lua')
        loaded=[]
        for name in entries[start:]:
            if name.endswith('.xml'):
                self.assertNotEqual('Bindings',ET.fromstring(source(name)).tag.rsplit('}',1)[-1])
            elif name.endswith('.lua'):
                if name=='MortoizeLocaleBridge.lua':break # Separate documentation adapter.
                v.execute(source(name));loaded.append(name)
        self.assertIn('WhisperProvider.lua',loaded)
        self.assertTrue(v.eval('GRM335.WhisperProvider'))
        self.assertEqual('grm',v.eval("W:Owner('?grm')"))
        self.assertEqual('grm',v.eval("W:Owner('?profile')"))
        v.execute("Event('CHAT_MSG_WHISPER','?grm profile MM, 5800','Hunter');Drain()")
        self.assertEqual(1,v.eval('Count(GRM335.Store.GetGuild().requestsV2)'))
        self.assertEqual(0,v.eval('NoteWrites'))

    def test_packaging_rejects_normal_ui_loading_of_implicit_bindings(self):
        config=load_config()
        # Valid payload keeps the binding file in the installer without a TOC entry.
        files=payloads(parse_lua=False)
        self.assertIn('ElvUI_GRM/Bindings.xml',files)
        with tempfile.TemporaryDirectory()as directory:
            temp=Path(directory)
            for name,origin in config['files'].items():
                dest=temp/origin;dest.parent.mkdir(parents=True,exist_ok=True)
                dest.write_bytes(files[name])
            toc=temp/config['files'][config['main_toc']]
            text=toc.read_text('utf-8-sig')
            toc.write_text(text.replace('WhisperProvider.lua','Bindings.xml\nWhisperProvider.lua'),'utf-8')
            with self.assertRaisesRegex(ValueError,'Bindings.xml is implicit'):
                payloads(temp,config,parse_lua=False)

    def test_registration_conflict_is_reported_without_claiming_success(self):
        v=runtime();v.execute('GRM335.WhisperProvider=nil')
        v.execute(source('WhisperProvider.lua'))
        self.assertFalse(v.eval('GRM335.WhisperProvider'))
        self.assertEqual('DUPLICATE_PROVIDER',v.eval('GRM335.WhisperProviderError'))

if __name__=='__main__':unittest.main(verbosity=2)
