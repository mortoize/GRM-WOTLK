"""Real PersonalData module: Calendar reads must never change native context."""
from pathlib import Path
import os,unittest
HERE=Path(__file__).resolve().parent
ns={'__file__':str(HERE/'test_personal.py')}
exec((HERE/'test_personal.py').read_text(encoding='utf-8-sig').split('lua,load=game()',1)[0],ns)
if os.environ.get('GRM_SOURCE'):ns['SRC']=Path(os.environ['GRM_SOURCE'])

class CalendarReader(unittest.TestCase):
 def game(self):
  v,_=ns['game']();v.execute('''P=GRM335.Personal;P:Login();CalendarFrame={};setters=0;CalendarSetAbsMonth=function()setters=setters+1;error("reader changed native context")end;CalendarGetDate=function()return 4,12,2,2026 end;viewMonth=12;viewYear=2026;offsets={};CalendarGetMonth=function(offset)local total=viewYear*12+viewMonth-1+(offset or 0);return total%12+1,math.floor(total/12),31 end;CalendarGetNumDayEvents=function(offset,day)offsets[offset]=true;return day==3 and 1 or 0 end;CalendarGetDayEvent=function()return "Raid",20,30,"GUILD_EVENT",nil,1,nil,nil,1 end''');return v
 def test_current_month_reads_seven_months_without_writes(self):
  v=self.game();v.execute('''P:CaptureExtra("CALENDAR_UPDATE_EVENT_LIST");assert(setters==0 and not P.scanningCalendar);local c=GRM335PersonalDB.characters[P:SelfKey()];assert(#c.extra.Calendar==7 and c.extra.Calendar[1]:find("2026-12-03",1,true));for i=0,6 do assert(offsets[i])end''')
 def test_foreign_view_cross_year_is_preserved(self):
  v=self.game();v.execute('''viewMonth=2;viewYear=2027;P:CaptureExtra("CALENDAR_UPDATE_EVENT_LIST");assert(setters==0 and viewMonth==2 and viewYear==2027);assert(offsets[-2] and offsets[4]);local c=GRM335PersonalDB.characters[P:SelfKey()];assert(c.extra.Calendar[1]:find("2026-12-03",1,true) and c.extra.Calendar[7]:find("2027-06-03",1,true))''')
 def test_deferred_notification_queue_drains(self):
  v=self.game();v.execute('''local queue=1;CalendarSetAbsMonth=function()setters=setters+1;queue=queue+1 end;local delivered=0;while queue>0 and delivered<50 do queue=queue-1;delivered=delivered+1;P:CaptureExtra("CALENDAR_UPDATE_EVENT_LIST")end;assert(queue==0 and delivered==1 and setters==0)''')
 def test_error_keeps_previous_snapshot_and_releases_guard(self):
  v=self.game();v.execute('''P:CaptureExtra("CALENDAR_UPDATE_EVENT_LIST");local c=GRM335PersonalDB.characters[P:SelfKey()];local old=c.extra.Calendar;CalendarGetMonth=function(offset)if offset then error("cold cache")end;return 12,2026,31 end;P:CaptureExtra("CALENDAR_UPDATE_EVENT_LIST");assert(c.extra.Calendar==old and not P.scanningCalendar and setters==0)''')
 def test_holidays_resets_and_declined_events_remain_filtered(self):
  v=self.game();v.execute('''CALENDAR_INVITESTATUS_DECLINED=2;CalendarGetNumDayEvents=function()return 4 end;CalendarGetDayEvent=function(offset,day,index)local kind=({"HOLIDAY","RAID_LOCKOUT","RAID_RESET","GUILD_EVENT"})[index];return "Hidden",20,0,kind,nil,1,nil,nil,2 end;P:CaptureExtra("CALENDAR_UPDATE_EVENT_LIST");local c=GRM335PersonalDB.characters[P:SelfKey()];assert(#c.extra.Calendar==0 and setters==0)''')
 def test_unavailable_calendar_date_preserves_previous_data(self):
  v=self.game();v.execute('''P:CaptureExtra("CALENDAR_UPDATE_EVENT_LIST");local c=GRM335PersonalDB.characters[P:SelfKey()];local old=c.extra.Calendar;CalendarGetDate=function()end;P:CaptureExtra("CALENDAR_UPDATE_EVENT_LIST");assert(c.extra.Calendar==old and setters==0)''')

if __name__=='__main__':unittest.main()
