# usb devices allowed on this machine (ids from lsusb); storage and hubs pinned to their
# interface class, so a spoofed id that also acts as a keyboard is blocked
{
  services.usbguard.rules = ''
    # Built-in (IDs checked with lsusb on this T14)
    allow id 27c6:6594 name "Goodix USB2.0 MISC" with-interface ff:00:00 # fingerprint reader
    allow id 30c9:0050 # camera
    allow id 8087:0033 # AX211 Bluetooth
    allow id 1d6b:0002 with-interface equals { 09:*:* } # USB 2.0 root hubs
    allow id 1d6b:0003 with-interface equals { 09:*:* } # USB 3.0 root hubs

    # Flash drives
    allow id 058f:6387 with-interface equals { 08:*:* } # Alcor Micro Flash Drive
    allow id 0781:5581 with-interface equals { 08:*:* } # SanDisk Ultra
    allow id 054c:0243 with-interface equals { 08:*:* } # Sony MicroVault
    allow id 05dc:c75c with-interface equals { 08:*:* } # Lexar JumpDrive
    allow id 048d:1165 with-interface equals { 08:*:* } # ITE Tech Flash

    # Hubs
    allow id 1a40:0801 with-interface equals { 09:*:* } # Terminus USB 2.0 Hub

    # Peripherals
    allow id 046d:c52f # Logitech Nano Receiver
    allow id 047f:02ee # Plantronics BT600
    allow id 046d:0ab5 # Logitech G733
    allow id 03f0:098d # HyperX Cloud Alpha Wireless
    allow id 28bd:0905 # XP-Pen Tablet
    allow id 05ac:12a8 # iPhone
  '';
}
