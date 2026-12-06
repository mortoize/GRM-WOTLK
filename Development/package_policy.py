"""GRM owns one distributable addon root; shared dependencies ship separately."""


def validate_grm_payload(files):
    if not files:
        raise ValueError('Empty GRM package')
    for name in files:
        parts = name.replace('\\', '/').split('/')
        if (len(parts) < 2 or parts[0] != 'ElvUI_GRM' or
                any(part in ('', '.', '..') for part in parts) or
                any(part.lower() == 'elvui_inspectdata' for part in parts)):
            raise ValueError('GRM packages may contain only ElvUI_GRM; install InspectData separately: ' + name)
    if 'ElvUI_GRM/ElvUI_GRM.toc' not in files:
        raise ValueError('GRM TOC missing')
    return True
