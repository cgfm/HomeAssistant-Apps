# WG-Easy 0.3.0

## Einrichten

1. Vor dem Update ein Home-Assistant-Backup der App anlegen. Die App verwendet weiterhin
   `/data/wireguard`. Eine bestehende v15-Datenbank bleibt maßgeblich. Eine alte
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

- Beim Assistenten Host und Port dort angeben. Die automatische Einrichtung verwendet
  die App-Optionen einmalig. DNS und Client-Routen werden bei der Ersteinrichtung
  vorbelegt. Spätere Änderungen in WG-Easy vornehmen. Bei einem geänderten
  WireGuard-Lauschport die App neu starten und die Routerweiterleitung prüfen.
  Bestehende Clientprofile bei Bedarf neu exportieren.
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
