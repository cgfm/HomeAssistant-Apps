# WG-Easy 0.3.1

## Einrichten

1. Vor dem Update ein Home-Assistant-Backup der App anlegen. Die App verwendet weiterhin
   `/data/wireguard`. Vor dem Update prüfen, ob `wg_port` dem gewünschten öffentlichen Port entspricht. Eine alte
   v14-Konfiguration im JSON-Format wird nicht automatisch importiert.
2. Home Assistant möglichst über HTTPS öffnen. Bei reinem HTTP im vertrauenswürdigen
   LAN ist `allow_http` erforderlich. Dann können Anmeldedaten mitgelesen werden.
3. Für den Assistenten das Passwort leer lassen und die App über die Seitenleiste öffnen.
   Das erste Administratorkonto sofort einrichten. Alternativ vor dem ersten Start
   `wg_host` (DNS-Name oder IP ohne Protokoll und Port), `username` (mindestens zwei
   Zeichen) und `password` (mindestens zwölf Zeichen) eintragen. Das Passwort nach
   erfolgreicher Anmeldung aus den App-Optionen entfernen.
4. Am Router nur UDP an Home Assistant weiterleiten. Bei den Standardwerten ist das
   extern 51820 auf intern 51820. Für einen externen Port 52525 beispielsweise
   `wg_port` auf 52525 setzen und 52525/UDP auf 51820/UDP weiterleiten.
   Wurde der Host-Port im Bereich Netzwerk geändert, diesen als Ziel verwenden.
5. In WG-Easy einen Client erstellen und die Konfiguration auf das Endgerät übertragen.
   Die Verbindung aus einem anderen Netz testen, zum Beispiel über Mobilfunk.

## Änderungen und Betrieb

- **Port ändern** — In der App-Konfiguration `wg_port` setzen, speichern und die App
  neu starten. Dieser Wert hat ab 0.3.1 Vorrang vor den beiden Portangaben in WG-Easy,
  auch wenn dort vorher ein eigener Port eingestellt war. Beim Einrichtungsassistenten
  denselben Wert angeben und nach Abschluss neu starten.
- **Netzwerk** — Der Host-Port unter „Netzwerk“ legt separat fest, wo Home Assistant
  Pakete annimmt. Eine Änderung dort allein ändert den Endpunkt im Clientprofil nicht.
  Der Container empfängt immer auf 51820/UDP und leitet intern zum Lauschport weiter.
- **Endgeräte** — Nach einem Portwechsel die Routerweiterleitung anpassen und bei
  vorhandenen Clients den Port bei `Endpoint` ändern oder das Profil erneut importieren.
  Die Schlüssel bleiben erhalten.
- Host, Zugangsdaten, DNS und Client-Routen werden nur bei der Ersteinrichtung aus
  den App-Optionen übernommen. Spätere Änderungen in WG-Easy vornehmen.
- Die Oberfläche ist ausschließlich über Home Assistant Ingress erreichbar.
  Alte Freigaben für TCP 51821 entfernen. Die WG-Easy-Anmeldung bleibt erforderlich.
- Das Container-Netz verwendet `eth0` unabhängig vom Namen der Netzwerkkarte des Hosts.
  Für den Betrieb müssen der Host-Kernel WireGuard und NAT für IPv4 und IPv6 unterstützen.
  Die App lädt keine Kernelmodule. IPv6-Internetzugriff benötigt zusätzlich IPv6-Routing
  und Weiterleitung im Container-Netz. Die Standardrouten umfassen beide Protokolle.
- Bei aktiviertem Volltunnel alle DNS- und Routing-Einstellungen nach dem Verbinden
  überprüfen. Für einen Split-Tunnel nur die gewünschten Netze in CIDR-Notation eintragen.

## Lokaler Test

Mit Docker und einem WireGuard-fähigen Linux-Kernel im App-Verzeichnis
`bash tests/smoke.sh` ausführen. Die Tests verwenden eigene Netzwerk-Namespaces
und temporäre Testdaten. Es werden keine Host-Ports veröffentlicht.
