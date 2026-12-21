unit UIcsGenerator;

interface

uses
  Forms, CheckLst;

  // index.html (spis treœci witryny): nag³ówek strony w UTF-8 i uk³ad na telefon
  function indexPageHead : string;
  procedure generateIcsCalendars (self : tform; periodId, periodName {nazwa strony}, folder, xslt, css, icsSQL, addText : string; GroupsChecked, lecturersChecked, resourcesChecked, DoNotGenerateTableOfCon : boolean; GList, LList, RList: TCheckListBox);

implementation

Uses Windows, Messages,  UFProgramSettings, UUtilityParent,
  SysUtils, Classes, Graphics, Controls,  Dialogs, ADODB, DM, UFSettings
  ,UFormConfig, StdCtrls, Buttons, ExtCtrls, StrHlder, ComCtrls, ufmain, uutilities, UCommon, AutoCreate, UFWWWGenerator, UProgress;


// telefon: kolumny tabeli jedna pod drug¹, ka¿da pod swoim nag³ówkiem (wiersze tabeli "rozpuszczone" - display: contents,
// kolejnoœæ: nag³ówek 1, kolumna 1, nag³ówek 2 ...). W index.html, a nie w menu.css - menu.css u¿ytkownik zmienia w programie.
function indexPageHead : string;
begin
  result :=
    '<meta charset="utf-8">'+#13#10+
    '<meta name="viewport" content="width=device-width, initial-scale=1">'+#13#10+
    '<link rel="stylesheet" href="menu.css" type="text/css" />'+#13#10+
    '<style>'+#13#10+
    '@media screen and (max-width: 760px) {'+#13#10+
    '  table.contents { width: 100%; border: 0; }'+#13#10+
    '  table.contents > tbody { display: flex; flex-direction: column; }'+#13#10+
    '  table.contents tr { display: contents; }'+#13#10+
    '  tr.contentsHeader td { background-color: inherit; padding: 6px; font-weight: bold; }'+#13#10+
    '  td.contentsColumn { margin-bottom: 1.2em; }'+#13#10+
    '  tr.contentsHeader td:nth-child(1) { order: 1; } td.contentsColumn:nth-child(1) { order: 2; }'+#13#10+
    '  tr.contentsHeader td:nth-child(2) { order: 3; } td.contentsColumn:nth-child(2) { order: 4; }'+#13#10+
    '  tr.contentsHeader td:nth-child(3) { order: 5; } td.contentsColumn:nth-child(3) { order: 6; }'+#13#10+
    '  #container ul.menu { padding: 0; margin: 4px 0; }'+#13#10+
    '  #container ul.menu a { padding-top: 8px; padding-bottom: 8px; }'+#13#10+
    '}'+#13#10+
    '</style>';
end;


type cclassbuffer =
  class
    bufferIsEmpty : boolean;
    dtstart     : string;
    dtend       : string;
    dtstamp     : string;
    uid         : string;
    description : string;
    location    : string;
    summary     : string;
    color       : string;
    internalid  : string;
    hour        : integer;
    day         : string;
    memory      : array of string;
    memoryCnt   : integer;
    procedure init;
    procedure  setBuffer(
      pdtstart    : string;
      pdtend      : string;
      pdtstamp    : string;
      puid        : string;
      pdescription: string;
      plocation   : string;
      psummary    : string;
      pcolor      : string;
      pinternalid : string;
      phour       : integer;
      pday        : string
    );
    function isContinuation (
      pdtstart    : string;
      pdtend      : string;
      pdtstamp    : string;
      puid        : string;
      pdescription: string;
      plocation   : string;
      psummary    : string;
      pcolor      : string;
      pinternalid : string;
      phour       : integer;
      pday        : string
    ) : boolean;
    function bflush : string;
    function searchMemory (s : string) : boolean;
  end;


procedure cclassbuffer.init;
begin
 bufferIsEmpty := true;
 memoryCnt := 0;
end;

procedure cclassbuffer.setBuffer;
begin
 bufferIsEmpty := false;
 dtstart     :=pdtstart    ;
 dtend       :=pdtend      ;
 dtstamp     :=pdtstamp    ;
 uid         :=puid        ;
 description :=pdescription;
 location    :=plocation   ;
 summary     :=psummary    ;
 color       :=pcolor      ;
 internalid  :=pinternalid ;
 hour        :=phour       ;
 day         :=pday        ;
end;

function cclassbuffer.isContinuation (
  pdtstart    : string;
  pdtend      : string;
  pdtstamp    : string;
  puid        : string;
  pdescription: string;
  plocation   : string;
  psummary    : string;
  pcolor      : string;
  pinternalid : string;
  phour       : integer;
  pday        : string
) : boolean;
begin
 result :=
    (phour       = hour+1       ) and
    (pday        = day          ) and
    (description = pdescription ) and
    (location    = plocation    ) and
    (summary     = psummary     );
end;

function cclassbuffer.searchMemory (s : string) : boolean;
var t : integer;
begin
  result := false;
  for t:=0 to memoryCnt-1 do begin
    if s =  memory[t] then begin
      result := true;
      exit;
    end;
  end;
end;

function cclassbuffer.bflush : string;
begin
  bufferIsEmpty := true;
  result:=
    'BEGIN:VEVENT' +#13#10+
    'DTSTART:'+dtstart +#13#10+ //+'Z' local time, no GMT
    'DTEND:'+dtend +#13#10+ //+'Z'
    'DTSTAMP:'+dtstamp +#13#10+ //+'Z'
    'UID:'+uid +#13#10+
    'CLASS:PUBLIC' +#13#10+
    //'CREATED:'+GetNowGMT(-timeZone) +#13#10+
    'DESCRIPTION:'+description +#13#10+
    //'LAST-MODIFIED:'+GetNowGMT(-timeZone) +#13#10+
    'LOCATION:'+location +#13#10+
    'SEQUENCE:0' +#13#10+
    'STATUS:CONFIRMED' +#13#10+
    'SUMMARY:'+summary +#13#10+
    'TRANSP:OPAQUE' +#13#10+
    //'CATEGORIES:Kategoria czerwona' +#13#10+
    'COLOR:'+color +#13#10+
    'INTERNALID:'+internalid +#13#10+
    'END:VEVENT';

  if searchMemory(internalid) then
    result := ''
  else begin
    SetLength(memory, memoryCnt+1);
    memory[memoryCnt] := internalid;
    memoryCnt := memoryCnt + 1;
  end;
end;

    procedure generateIcsCalendars;
    var queryClasses : tadoquery;
        outf : textFile;
        Class_ : TClass_;
        icsDone, icsTotal : integer; // 2026-12: the progress bar - calendars ready / all

        // ------------------------------------------------------
       procedure write(m : string);
       begin
          if (trim(m)<>'') then
             WriteLn(outf, UTF8Encode(trim(m)));
        end;

        procedure tableOfContens;
        var t : integer;
            f : textFile;
            fh : textFile;
        begin
          AssignFile(F, folder+'\layout.xslt');
          Rewrite(F);
          // UTF-8 (zapisany wczeœniej szablon mo¿e mieæ jeszcze encoding="windows-1250")
          WriteLn(f, UTF8Encode(
             replace(
               replace(
                 replace(xslt
                   ,'%R1.', fprogramsettings.profileObjectNameLs.Text)
                 ,'%R2.', fprogramsettings.profileObjectNameGs.Text)
               ,'encoding="windows-1250"', 'encoding="utf-8"')
          ));
          CloseFile(F);

          assignFile(F, Folder+'\menu.css');
          Rewrite(F);
          WriteLn(f, UTF8Encode(css)); // UTF-8 jak index.html
          CloseFile(F);

          if DoNotGenerateTableOfCon then   AssignFile(F, Folder+'\eraseme.htm')
                                             else   AssignFile(F, Folder+'\index.xml');
          Rewrite(F);

          if DoNotGenerateTableOfCon then   AssignFile(fh, Folder+'\eraseme2.htm')
                                             else   AssignFile(fh, Folder+'\index.html');
          Rewrite(fh);
          WriteLn(fh, UTF8Encode('<!DOCTYPE html>'));
          WriteLn(fh, UTF8Encode('<html>'));
          WriteLn(fh, UTF8Encode('<head>'));
          WriteLn(fh, UTF8Encode(indexPageHead));
          WriteLn(fh, UTF8Encode('<title>Zajêcia'+FWWWGenerator.titleSuffixText+'</title>')); //2026-11: was "Plansoft.org - zajêcia", + "Tytu³: Przyrostek"
          //2026-11: website icon (favicon.png in the folder of the website)
          WriteLn(fh, UTF8Encode('<link rel="icon" type="image/png" href="favicon.png">'));
          WriteLn(fh, UTF8Encode('</head>'));
          WriteLn(fh, UTF8Encode('<body>'));
          // wygl¹d (kolory, czcionki) w menu.css - zak³adka Zaawansowane - css
          WriteLn(fh, UTF8Encode('<h1 class="pageName">'+XMLescapeChars(periodName)+'</h1>'));
          WriteLn(fh, UTF8Encode('<div class="description">'+XMLescapeChars(AddText)+'</div>'));
          WriteLn(fh, UTF8Encode('<table border="1" class="contents">'));
          WriteLn(fh, UTF8Encode('<tr class="contentsHeader">'));
          if GroupsChecked     then WriteLn(fh, UTF8Encode('<td>Grupy</td>'));
          if lecturersChecked  then WriteLn(fh, UTF8Encode('<td>Wyk&#322;adowcy</td>'));
          if ResourcesChecked  then WriteLn(fh, UTF8Encode('<td>Zasoby</td>'));
          WriteLn(fh, UTF8Encode('</tr>'));
          WriteLn(fh, UTF8Encode('<tr>'));

          WriteLn(f, '<?xml version="1.0" encoding="utf-8"?>');
          WriteLn(f, '<?xml-stylesheet type="text/xsl" href="layout.xslt"?>');
          WriteLn(f, '<xml>');
          WriteLn(f, '<title name="Plansoft.org - '+fprogramSettings.profileObjectNameClassgen.Text+'"></title>');
          WriteLn(f, '<period name="'+XMLescapeChars(periodName)+'"></period>');
          WriteLn(f, '<description text="'+XMLescapeChars(AddText)+'"></description>');
          WriteLn(f, '<data>');
             If GroupsChecked Then Begin
               WriteLn(fh, UTF8Encode('<td class="contentsColumn"><div id="container"><ul class="menu">'));
               for t := 0 to GList.Count - 1 do begin
                 if GList.Checked[t] then begin
                   WriteLn(F, '  <gro href="'+XMLescapeChars(StringToValidFileName(GList.Items[t]))+'.ics'+'" text="'+XMLescapeChars(GList.Items[t])+'"/>');
                   WriteLn(fh, UTF8Encode('<a href="'+XMLescapeChars(StringToValidFileName(GList.Items[t]))+'.ics">'+XMLescapeChars(GList.Items[t])+'</a>'));
                 end;
               end;
               WriteLn(fh, UTF8Encode('</ul></div></td>'));
             end;

             If lecturersChecked Then Begin
               WriteLn(fh, UTF8Encode('<td class="contentsColumn"><div id="container"><ul class="menu">'));
               for t := 0 to LList.Count - 1 do begin
                 if LList.Checked[t] then begin
                   WriteLn(F, '  <lec href="'+XMLescapeChars(StringToValidFileName(LList.Items[t]))+'.ics'+'" text="'+XMLescapeChars(LList.Items[t])+'"/>');
                   WriteLn(fh, UTF8Encode('<a href="'+XMLescapeChars(StringToValidFileName(LList.Items[t]))+'.ics">'+XMLescapeChars(LList.Items[t])+'</a>'));
                 end;
               end;
               WriteLn(fh, UTF8Encode('</ul></div></td>'));
             end;
              If ResourcesChecked Then Begin
               WriteLn(fh, UTF8Encode('<td class="contentsColumn"><div id="container"><ul class="menu">'));
               for t := 0 to RList.Count - 1 do begin
                 if RList.Checked[t] then begin
                   WriteLn(F, '  <res href="'+XMLescapeChars(StringToValidFileName(RList.Items[t]))+'.ics'+'" text="'+XMLescapeChars(RList.Items[t])+'"/>');
                   WriteLn(fh, UTF8Encode('<a href="'+XMLescapeChars(StringToValidFileName(RList.Items[t]))+'.ics">'+XMLescapeChars(RList.Items[t])+'</a>'));
                 end;
               end;
               WriteLn(fh, UTF8Encode('</ul></div></td>'));
              end;
          WriteLn(f, '</data>');
          WriteLn(f, '<who lastupdatetext="Aktualizacja: '+DateTimeToStr(Now())+'"></who>');
          WriteLn(f, '<extraText text="Plik iKalendarza mog¹ byæ otwierane w Microsoft Outlook, Google Kalendarz, Apple iCal oraz Mozilla Calendar"></extraText>');
          WriteLn(f, '<href1 href="https://support.google.com/calendar/answer/37118?hl=pl" text="Kliknij w ten link aby dowiedzieæ siê jak zaimportowaæ rozk³ad zajêæ do Google Kalendarza"  ></href1>');
          WriteLn(f, '<href2 href="http://calendar.zoznam.sk/icalendar/ical-pl.php" text="Kliknij w ten link aby dowiedzieæ siê jeszcze wiêcej na temat iKalendarzy"  ></href2>');


          WriteLn(f, '</xml>');

          flush(f);
          CloseFile(F);
          ConvertAnsiFileToUtf8(Folder + iif(DoNotGenerateTableOfCon, '\eraseme.htm', '\index.xml'));

          WriteLn(fh, UTF8Encode('</tr>'));
          WriteLn(fh, UTF8Encode('</table>'));
          WriteLn(fh, UTF8Encode('<div class="lastUpdate">Aktualizacja: '+DateTimeToStr(Now())+'</div>'));
          WriteLn(fh, UTF8Encode('<div class="extraText">Plik iKalendarza mog&#261; by&#263; otwierane w Microsoft Outlook, Google Kalendarz, Apple iCal oraz Mozilla Calendar</div>'));
          WriteLn(fh, UTF8Encode('<br/><a href="https://support.google.com/calendar/answer/37118?hl=pl" target="_blank">Kliknij w ten link aby dowiedzie&#263; si&#281; jak zaimportowa&#263; rozk&#322;ad zaj&#281;&#263; do Google Kalendarza</a>'));
          WriteLn(fh, UTF8Encode('<br/><a href="http://calendar.zoznam.sk/icalendar/ical-pl.php" target="_blank">Kliknij w ten link aby dowiedzie&#263; si&#281; jeszcze wi&#281;cej na temat iKalendarzy</a>'));
          WriteLn(fh, UTF8Encode('</body>'));
          WriteLn(fh, UTF8Encode('</html>'));
          flush(fh);
          CloseFile(fh);
          if not fmain.silentMode then begin
              ShowFolder(Folder);
              if defaultBrowserIsChrome then begin
                  SError('Zrobione! Otwórz plik index.html za pomoc¹ Internet Explorer lub Firefox lub umieœæ go na serwerze www. Wiêcej na ten temat w podrêczniku u¿ytkownika');
              end;
              uUtilityParent.ExecuteFile(Folder+'\index.html','','',SW_SHOWMAXIMIZED);
          end;
        end;

        // ------------------------------------------------------
        procedure recreateCalendar( calendarName : string);
        begin
          //setStatus('Tworzenie kalendarza: ' + calendarName);
          write('BEGIN:VCALENDAR');

          write('PRODID:-//Google Inc//Google Calendar 70.9054//EN');
          write('VERSION:2.0');
          write('CALSCALE:GREGORIAN');
          write('METHOD:PUBLISH');
          write('X-WR-CALNAME:'+ calendarName);
          write('X-WR-TIMEZONE:Europe/Warsaw');
          write('X-WR-CALDESC:'+'Kalendarz zosta³ utworzony za pomoc¹ programu www.Plansoft.org\nCalendar has been created by www.Plansoft.org');
          write('BEGIN:VTIMEZONE');
          write('TZID:Europe/Warsaw');
          write('X-LIC-LOCATION:Europe/Warsaw');
          write('BEGIN:DAYLIGHT');
          write('TZOFFSETFROM:+0100');
          write('TZOFFSETTO:+0200');
          write('TZNAME:CEST');
          write('DTSTART:19700329T020000');
          write('RRULE:FREQ=YEARLY;BYMONTH=3;BYDAY=-1SU');
          write('END:DAYLIGHT');
          write('BEGIN:STANDARD');
          write('TZOFFSETFROM:+0200');
          write('TZOFFSETTO:+0100');
          write('TZNAME:CET');
          write('DTSTART:19701025T030000');
          write('RRULE:FREQ=YEARLY;BYMONTH=10;BYDAY=-1SU');
          write('END:STANDARD');
          write('END:VTIMEZONE');
        end;

        // ------------------------------------------------------
        function TextoutResource ( code : shortString; plabel : shortString; Class_ : TClass_; presources : string) : string;
        begin
          if plabel <> '' then plabel := plabel + ': ';
          if code = 'ALL_RES' then result := plabel + presources
                              else result := plabel + ucommon.getResourcesByType(code, Class_.CALC_RESCAT_IDS, presources );
        end;
        // ------------------------------------------------------
        function getEventDescription(codes, combovalues : array of shortString; pTS : TTimeStamp; pZajecia: Integer; plecturers, pgroups, presources : string) : string;
        var t : integer;
            Token, s : string;
            Status : Integer;
        begin

         //Remove EOLS from the subject Name
         Class_.SUB_NAME := SearchAndReplace(Class_.SUB_NAME,char(10),'');

         For t := 0 To high(codes) Do Begin
           if  codes[t]= 'L'          then Token := combovalues[t] + ': ' + plecturers        else
           if  codes[t]= 'L+'         then Token := combovalues[t] + ': ' + plecturers        else
           if  codes[t]= 'G'          then Token := combovalues[t] + ': ' + pgroups           else
           if  codes[t]= 'S'          then Token := combovalues[t] + ': ' + Class_.SUB_NAME   else
           if  codes[t]= 'F'          then Token := combovalues[t] + ': ' + Class_.FOR_NAME   else
           if  codes[t]= 'SF'         then Token := combovalues[t] + ': ' + Class_.SUB_NAME+'('+Class_.FOR_NAME+')' else
           if  codes[t]= 'SF+'         then Token := combovalues[t] + ': ' + Class_.SUB_NAME+'('+Class_.FOR_NAME+')' else
           if  codes[t]= 'OWNER'      then Token := combovalues[t] + ': ' + Class_.Owner      else
           if  codes[t]= 'CREATED_BY' then Token := combovalues[t] + ': ' + Class_.Created_by else
           if  codes[t]= 'NONE'       then {}                                else
           if  codes[t]= 'DESC1'      then Token := combovalues[t] + ': ' + Class_.desc1      else
           if  codes[t]= 'DESC2'      then Token := combovalues[t] + ': ' + Class_.desc2      else
           if  codes[t]= 'DESC3'      then Token := combovalues[t] + ': ' + Class_.desc3      else
           if  codes[t]= 'DESC4'      then Token := combovalues[t] + ': ' + Class_.desc4      else
           if  codes[t]= 'ALL_RES'    then Token := combovalues[t] + ': ' + presources
           else token := TextOutResource ( codes[t], combovalues[t], Class_, presources);

           S := Merge(S, Token, '\r\n');
         End;
         result := s;
        end;

        // ------------------------------------------------------
        function getEventTitle(code : shortString; pTS : TTimeStamp; pZajecia: Integer; plecturers, pgroups, presources : string) : string;
        var Token  : string;
            Status : Integer;
        begin
           //Remove EOLS from the subject Name
           Class_.SUB_NAME := SearchAndReplace(Class_.SUB_NAME,char(10),'');

           Token := '';
           if  code= 'L'          then Token := plecturers        else
           if  code= 'L+'          then Token := plecturers        else
           if  code= 'G'          then Token := pgroups           else
           if  code= 'S'          then Token := Class_.SUB_NAME   else
           if  code= 'F'          then Token := Class_.FOR_NAME   else
           if  code= 'SF'         then Token := Class_.SUB_NAME+'('+Class_.FOR_NAME+')' else
           if  code= 'SF+'        then Token := Class_.SUB_NAME+'('+Class_.FOR_NAME+')' else
           if  code= 'OWNER'      then Token := Class_.Owner      else
           if  code= 'CREATED_BY' then Token := Class_.Created_by else
           if  code= 'NONE'       then {}                         else
           if  code= 'DESC1'      then Token := Class_.desc1      else
           if  code= 'DESC2'      then Token := Class_.desc2      else
           if  code= 'DESC3'      then Token := Class_.desc3      else
           if  code= 'DESC4'      then Token := Class_.desc4      else
           if  code= 'ALL_RES'    then Token := presources
           else token := TextOutResource ( code, '' , Class_, presources );

           if isBlank(token) then token := '<Skonfiguruj ustawienia>';

         result := token;
        end;

        // ------------------------------------------------------
        function getEventColor(pcolor : shortString; pTS : TTimeStamp; pZajecia: Integer; lcolor, gcolor, rcolor : integer) : string;
        var Token  : integer;
            Status : Integer;
        begin

           token := 0;
           if  pcolor= 'L'          then Token := lcolor        else
           if  pcolor= 'G'          then Token := gcolor           else
           if  pcolor= 'S'          then Token := class_.sub_colour  else
           if  pcolor= 'F'          then Token := class_.for_colour   else
           if  pcolor= 'OWNER'      then Token := class_.owner_colour      else
           if  pcolor= 'CREATED_BY' then Token := class_.creator_colour else
           if  pcolor= 'NONE'       then {}                         else
           if  pcolor= 'DESC1'      then Token := iif(isBlank(Class_.desc1),clRed,clSilver)      else
           if  pcolor= 'DESC2'      then Token := iif(isBlank(Class_.desc2),clRed,clSilver)      else
           if  pcolor= 'DESC3'      then Token := iif(isBlank(Class_.desc3),clRed,clSilver)      else
           if  pcolor= 'DESC4'      then Token := iif(isBlank(Class_.desc4),clRed,clSilver)      else
           if  pcolor= 'ALL_RES'    then Token := rcolor;

         result := DelphiColourToHTML(token);
        end;

        // ------------------------------------------------------
        procedure GoogleExport ( pExportChecked : boolean;
                                 presourceList : TCheckListBox;
                                 presourceName, presAlias : shortString;
                                 pcolor: shortstring;
                                 pcode: shortstring;
                                 pcodes, pcombovalues : array of shortString);
        var resIndex,x        : integer;
            yyyy,mm,dd : integer;
            hh1, mm1, hh2, mm2 : integer;
            day        : ttimestamp;
            plecturers : string;
            pgroups    : string;
            presources : string;
            pGoogleLocations : string;
            debugString : string;
            id, title, description, location, ecolor: string;
            timeZone : integer;
            lcolor, gcolor, rcolor : integer;
            classbuffer : cclassbuffer;
            ChildsAndParents : string;
            currentResource : string;

        begin
          timeZone := 0;
          If pExportChecked Then Begin
            for resIndex := 0 to presourceList.Count - 1 do begin
              if presourceList.Checked[resIndex] then begin
                // 2026-12: the progress bar and the step for the diagnostics of the batch export
                wwwDiagStep := 'kalendarz ICS: ' + presourceList.Items[resIndex];
                if icsTotal > 0 then
                  progressSet(round(icsDone * 100 / icsTotal), 'Tworzenie kalendarzy ICS (' + IntToStr(icsDone + 1) + ' z ' +
                              IntToStr(icsTotal) + '): ' + presourceList.Items[resIndex]);
                inc(icsDone);

                try
                  AssignFile(outf, Folder+'\' + StringToValidFileName(presourceList.Items[resIndex])+'.ics');
                  Rewrite(outf);
                except
                    on E:exception do begin
                     CopyToClipboard( Folder+'\' + StringToValidFileName(presourceList.Items[resIndex])+'.ics');
                     raise;
                    end;
                end;
                classbuffer := cclassbuffer.create;
                classbuffer.init;
                recreateCalendar( presourceList.Items[resIndex] + ' ' + presourceName );

                // 2026-12: the same resources as on the WWW timetable (UFWWWGenerator tcurrentChartClasses.init): exclusive parents
                // too and only the exclusions with print_exclusion='+' (it was: true, true, true - no exclusive parents, all
                // exclusions). Duplicates (a class of a parent also written to the child) are skipped by cclassbuffer.bflush.
                ChildsAndParents := getChildsAndParents (inttostr(integer( presourceList.Items.Objects[resIndex])), '', true, false, false {= UFWWWGenerator printMode, always false});
                for x := 1 To WordCount(ChildsAndParents,[';']) do begin
                  currentResource := ExtractWord(x, ChildsAndParents, [';']);

											with queryClasses do begin
											  try
                        //2020.05.02 Include also parent classes on the printouts (like Inauguracja roku)
											  dmodule.openSQL(queryClasses, IcsSQL + ' and c.id in (select cla_id from '+presAlias+'_cla where '+presAlias+'_id = :pres_id) order by day, hour'
											  //dmodule.openSQL(queryClasses, sqlHolder.Lines.Text + ' and c.id in (select cla_id from '+presAlias+'_cla where is_child=''N'' and '+presAlias+'_id = :pres_id) order by day, hour'
												,'pres_id='      + currentResource +
												 ';per_id_from1='+ periodId    +
												 ';per_id_to1='  + periodId    +
												 ';per_id_from2='+ periodId    +
												 ';per_id_to2='  + periodId
												 );
											  open;
											  except
												on E:exception do begin
												 CopyToClipboard( queryClasses.SQL.text);
												 raise;
												end;
											  end;

											  First;
											  while not Eof do begin
												//add event

												 yyyy       := fieldByName('day_yyyy').AsInteger;
												 mm         := fieldByName('day_mm').AsInteger;
												 dd         := fieldByName('day_dd').AsInteger;
												 day        := dateTimeToTimeStamp(fieldByName('day').AsDateTime);
												 plecturers := fieldByName('lecturers').AsString;
												 pgroups    := fieldByName('groups').AsString;
												 presources := fieldByName('resources').AsString;
												 lcolor     := fieldByName('lcolor').AsInteger;
												 gcolor     := fieldByName('gcolor').AsInteger;
												 rcolor     := fieldByName('rcolor').AsInteger;
												 pgoogleLocations := fieldByName('google_locations').AsString;
												 id         := fieldByName('Id').AsString;

                         with Class_ do begin
                           id                 := fieldbyname('id').asinteger;
                           day                := datetimetotimestamp(fieldbyname('day').asdatetime);
                           hour               := fieldbyname('hour').asinteger;
                           fill               := fieldbyname('fill').asinteger;
                           sub_id             := fieldbyname('sub_id').asinteger;
                           for_id             := fieldbyname('for_id').asinteger;
                           for_kind           := fieldbyname('for_kind').asString;
                           sub_abbreviation   := Copy(fieldbyname('sub_abbreviation').asString, 1, 30);
                           sub_name           := Copy(fieldbyname('sub_name').asString, 1, 100);
                           sub_colour         := fieldbyname('sub_colour').asinteger;
                           for_colour         := fieldbyname('for_colour').asinteger;
                           owner_colour       := fieldbyname('owner_colour').asinteger;
                           creator_colour     := fieldbyname('creator_colour').asinteger;
                           class_colour       := fieldbyname('class_colour').asinteger;
                           desc1              := fieldbyname('desc1').asString;
                           desc2              := fieldbyname('desc2').asString;
                           desc3              := fieldbyname('desc3').asString;
                           desc4              := fieldbyname('desc4').asString;
                           for_abbreviation   := fieldbyname('for_abbreviation').asString;
                           for_name           := fieldbyname('for_name').asString;
                           calc_lecturers     := fieldbyname('calc_lecturers').asString;
                           calc_groups        := fieldbyname('calc_groups').asString;
                           calc_rooms         := fieldbyname('calc_rooms').asString;
                           calc_lec_ids       := fieldbyname('calc_lec_ids').asString;
                           calc_gro_ids       := fieldbyname('calc_gro_ids').asString;
                           calc_rom_ids       := fieldbyname('calc_rom_ids').asString;
                           calc_rescat_ids    := fieldbyname('calc_rescat_ids').asString;
                           created_by         := fieldbyname('created_by').asString;
                           owner              := fieldbyname('owner').asString;
                         end;

												 if not gridDefinition.hourNumberToHourFromTo (fieldByName('hour').AsInteger, fieldByName('fill').AsInteger, hh1, mm1, hh2, mm2) then begin
												   SError( format('Nie mo¿na okreœliæ godziny rozpoczêcia lub zakoñczenia dla zajêcia nr %s.'+cr+'Uzupe³nij kolumny Godz.od, Godz.do', [fieldByName('hour').AsString]));
												   queryClasses.Free;
												   autocreate.GRIDSShowModalAsBrowser;
												   exit;
												 end;

												 ecolor       := getEventColor     (pcolor, day , fieldByName('Hour').AsInteger, lcolor, gcolor, rcolor);
												 title        := getEventTitle      (pcode, day , fieldByName('Hour').AsInteger, plecturers, pgroups, presources);
												 description  := getEventDescription(pcodes
																				   ,pcomboValues
																				   ,day, fieldByName('Hour').AsInteger, plecturers, pgroups, presources);
												 location    := pgoogleLocations;

												 {
												 The algorithm:
													if loop:
													  bufor empty
														  setBuffer
													  bufor not empty
														  isContinuation? => splice classes
														  otherwise flush and setBuffer

													finalization:
														bufor not empty => flush

												 }

												 if classbuffer.bufferIsEmpty then begin
												   classbuffer.setBuffer(
													 FormatFloat('0000',yyyy)+FormatFloat('00',mm)+FormatFloat('00',dd)+'T'+ FormatFloat('00',hh1-timeZone)+FormatFloat('00',mm1)+FormatFloat('00',0)
													 ,FormatFloat('0000',yyyy)+FormatFloat('00',mm)+FormatFloat('00',dd)+'T'+ FormatFloat('00',hh2-timeZone)+FormatFloat('00',mm2)+FormatFloat('00',0)
													 ,FormatFloat('0000',yyyy)+FormatFloat('00',mm)+FormatFloat('00',dd)+'T'+ FormatFloat('00',hh1-timeZone)+FormatFloat('00',mm1)+FormatFloat('00',0)
													 ,fieldByName('id').AsString
													 ,description
													 ,location
													 ,title
													 ,ecolor
													 ,Id
													 ,fieldByName('Hour').AsInteger
													 ,uutilityparent.dateToYYYYMMDD( fieldByName('day').AsDateTime )
												   );
												 end else begin
												   //buffer is not empty
												   if classbuffer.isContinuation(
													 FormatFloat('0000',yyyy)+FormatFloat('00',mm)+FormatFloat('00',dd)+'T'+ FormatFloat('00',hh1-timeZone)+FormatFloat('00',mm1)+FormatFloat('00',0)
													 ,FormatFloat('0000',yyyy)+FormatFloat('00',mm)+FormatFloat('00',dd)+'T'+ FormatFloat('00',hh2-timeZone)+FormatFloat('00',mm2)+FormatFloat('00',0)
													 ,FormatFloat('0000',yyyy)+FormatFloat('00',mm)+FormatFloat('00',dd)+'T'+ FormatFloat('00',hh1-timeZone)+FormatFloat('00',mm1)+FormatFloat('00',0)
													 ,fieldByName('id').AsString
													 ,description
													 ,location
													 ,title
													 ,ecolor
													 ,Id
													 ,fieldByName('Hour').AsInteger
													 ,uutilityparent.dateToYYYYMMDD( fieldByName('day').AsDateTime )
												   )
												   then begin
													 //is continuation : splice classes
													 classbuffer.dtend := FormatFloat('0000',yyyy)+FormatFloat('00',mm)+FormatFloat('00',dd)+'T'+ FormatFloat('00',hh2-timeZone)+FormatFloat('00',mm2)+FormatFloat('00',0);
													 classbuffer.uid := classbuffer.uid +'+'+ fieldByName('id').AsString;
													 classbuffer.internalid := classbuffer.internalid +'+'+ Id;
													 //hour also needs to be updated for the sake of splice with 3rd block
													 classbuffer.hour  := fieldByName('Hour').AsInteger;
												   end else begin
													 //is not continuation
                           write ( classbuffer.bflush );
													 classbuffer.setBuffer(
													   FormatFloat('0000',yyyy)+FormatFloat('00',mm)+FormatFloat('00',dd)+'T'+ FormatFloat('00',hh1-timeZone)+FormatFloat('00',mm1)+FormatFloat('00',0)
													   ,FormatFloat('0000',yyyy)+FormatFloat('00',mm)+FormatFloat('00',dd)+'T'+ FormatFloat('00',hh2-timeZone)+FormatFloat('00',mm2)+FormatFloat('00',0)
													   ,FormatFloat('0000',yyyy)+FormatFloat('00',mm)+FormatFloat('00',dd)+'T'+ FormatFloat('00',hh1-timeZone)+FormatFloat('00',mm1)+FormatFloat('00',0)
													   ,fieldByName('id').AsString
													   ,description
													   ,location
													   ,title
													   ,ecolor
													   ,Id
													   ,fieldByName('Hour').AsInteger
													   ,uutilityparent.dateToYYYYMMDD( fieldByName('day').AsDateTime )
													 );
												   end;
												 end;

												Next;
											  end;
											  if not classbuffer.bufferIsEmpty then
                           write ( classbuffer.bflush );
											end;

                End;

                write ('END:VCALENDAR');
                classbuffer.free;
                flush(outf);
                CloseFile(outf);
              end;
            end;
          end;
        end;

    // 2026-12: the progress bar - the number of calendars (checked items of the exported lists)
    function checkedCount(exportChecked : boolean; L : TCheckListBox) : integer;
    var t : integer;
    begin
      result := 0;
      if exportChecked then
        for t := 0 to L.Count - 1 do if L.Checked[t] then inc(result);
    end;

    begin
      icsDone  := 0;
      icsTotal := checkedCount(GroupsChecked, GList) + checkedCount(ResourcesChecked, RList) + checkedCount(LecturersChecked, LList);
      progressBegin(0, 'Tworzenie kalendarzy ICS');
      try
      queryClasses := tadoquery.Create(self);

      if (getCode (FSettings.GD1)='NONE') or (getCode (FSettings.RD1)='NONE') or (getCode (FSettings.LD1)='NONE') then
          SError('Przed uruchomieniem eksportu danych uruchom Ustawienia i zdefiniuj jakie dane powinny zostaæ wys³ane do iKalendarz')
      else begin
          with FSettings Do begin
            googleExport ( GroupsChecked    , GList , fprogramsettings.profileObjectNameG.Text  , 'GRO', getCode(GViewType), getCode (GD1),  [ getCode (GD2),getCode (GD3),getCode (GD4),getCode (GD5) ], [ getValue(GD2),getValue(GD3),getValue(GD4),getValue(GD5) ] );
            googleExport ( ResourcesChecked , RList , 'Zasób'                                   , 'ROM', getCode(RViewType), getCode (RD1),  [ getCode (RD2),getCode (RD3),getCode (RD4),getCode (RD5) ], [ getValue(RD2),getValue(RD3),getValue(RD4),getValue(RD5) ] );
            googleExport ( LecturersChecked , LList , fprogramsettings.profileObjectNameL.Text  , 'LEC', getCode(LViewType), getCode (LD1),  [ getCode (LD2),getCode (LD3),getCode (LD4),getCode (LD5) ], [ getValue(LD2),getValue(LD3),getValue(LD4),getValue(LD5) ] );
            fmain.wlog('tableOfContens : Start');
            tableOfContens;
            fmain.wlog('tableOfContens : End');
          end;
      end;
      //setStatus('');
      queryClasses.Free;
      finally
        progressEnd;
      end;
    end;



end.
