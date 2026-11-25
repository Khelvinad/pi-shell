import QtQuick
import Quickshell.Io

// Weather backend (wttr.in): 10 min refresh, today + 2-day forecast, details + next 8 hourly slots
Item {
    id: weatherBackend

    signal weatherUpdated(var fields)
    // "" = locate by IP, otherwise "lat,lon"
    property string query: ""
    property bool _pending: false
    readonly property bool busy: weatherProcess.running
    onQueryChanged: reload()

    function reload() {
        if (weatherProcess.running) { _pending = true; return; }
        weatherProcess.command = ["bash", "-c", weatherProcess.script, "qs-weather", query];
        weatherProcess.running = true;
    }

    Process {
        id: weatherProcess
        readonly property string script:
          "for attempt in 1 2 3; do\n" +
          "  RAW=$(curl --max-time 15 --retry 2 --retry-delay 3 -sf \"https://wttr.in/$1?format=j1\" 2>/dev/null)\n" +
          "  [ -n \"$RAW\" ] && echo \"$RAW\" | python3 -c \"\nimport sys,json,sys\ntry:\n d=json.load(sys.stdin)\n c=d['current_condition'][0]\n w=d['weather'][0]\n a=d['nearest_area'][0]\n print('CITY:'+a['areaName'][0]['value']+', '+a['country'][0]['value'])\n print('TEMP:'+c['temp_C'])\n print('FEEL:'+c['FeelsLikeC'])\n print('DESC:'+c['weatherDesc'][0]['value'])\n print('HUMIDITY:'+c['humidity'])\n print('WIND:'+c['windspeedKmph'])\n print('MAX:'+w['maxtempC'])\n print('MIN:'+w['mintempC'])\n import time\n x=(w.get('astronomy') or [{}])[0]\n print('UV:'+str(c.get('uvIndex','')))\n print('PRESSURE:'+str(c.get('pressure','')))\n print('VIS:'+str(c.get('visibility','')))\n print('CLOUD:'+str(c.get('cloudcover','')))\n print('WINDDIR:'+str(c.get('winddir16Point','')))\n print('PRECIP:'+str(c.get('precipMM','')))\n print('SUNRISE:'+x.get('sunrise',''))\n print('SUNSET:'+x.get('sunset',''))\n print('MOON:'+x.get('moon_phase',''))\n print('RAINCHANCE:'+str(max([int(h.get('chanceofrain') or 0) for h in (w.get('hourly') or [])] or [0])))\n hn=time.localtime().tm_hour*100\n hs=[]\n for di,day in enumerate(d.get('weather',[])[:2]):\n  for h in day.get('hourly') or []:\n   t=int(h.get('time') or 0)\n   if di==0 and t+300<=hn: continue\n   ds=(h.get('weatherDesc') or [{'value':''}])[0]['value'].strip().replace('|',' ').replace(';',' ')\n   hs.append(str(di)+'|'+str(t)+'|'+str(h.get('tempC',''))+'|'+str(h.get('chanceofrain',''))+'|'+ds)\n print('HOURLY:'+';'.join(hs[:8]))\n for i,day in enumerate(d.get('weather',[])[:3]):\n  hr=day.get('hourly') or []\n  mid=hr[len(hr)//2] if hr else {}\n  desc=(mid.get('weatherDesc') or [{'value':''}])[0]['value']\n  print('FDATE'+str(i)+':'+day.get('date',''))\n  print('FMAX'+str(i)+':'+day.get('maxtempC',''))\n  print('FMIN'+str(i)+':'+day.get('mintempC',''))\n  print('FDESC'+str(i)+':'+desc.strip())\nexcept: pass\n\" 2>/dev/null && exit 0\n" +
          "  sleep 10\n" +
          "done"
        property var _fields: ({})
        stdout: SplitParser {
          onRead: (line) => {
            var idx = line.indexOf(":");
            if (idx < 0) return;
            var key = line.substring(0, idx);
            var val = line.substring(idx + 1).trim();
            weatherProcess._fields[key] = val;
          }
        }
        onRunningChanged: {
          if (!running) {
            if (weatherBackend._pending) { weatherBackend._pending = false; weatherProcess._fields = {}; weatherBackend.reload(); return; }
            if (Object.keys(weatherProcess._fields).length > 0) {
              weatherBackend.weatherUpdated(weatherProcess._fields);
              weatherProcess._fields = {};
            } else {
              weatherRetryTimer.restart();
            }
          }
        }
    }
    Timer {
        id: weatherRetryTimer
        interval: 30000; repeat: false
        onTriggered: weatherBackend.reload()
    }
    Timer {
        interval: 600000; running: true; repeat: true
        onTriggered: weatherBackend.reload()
    }
}
