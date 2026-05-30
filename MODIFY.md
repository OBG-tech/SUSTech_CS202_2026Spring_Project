# 淇�敼璁板綍

## 2026/05/14

- 淇�敼 `CPU_Project/CPU_Project.srcs/sources_1/new/TopDebug.v`锛氳ˉ鍏� `DebugController` 鍦ㄩ《灞備腑鐨勫疄渚嬪寲锛岃繛鎺� UART 鎺ユ敹/鍙戦€佷俊鍙枫€丆PU 鎺у埗淇″彿銆佸瘎瀛樺櫒 debug 璇诲彇淇″彿銆佹寚浠ゅ瓨鍌ㄥ櫒 debug 淇″彿銆佹暟鎹�瓨鍌ㄥ櫒 debug 淇″彿鍜� PC debug 淇″彿锛涘悓鏃跺皢 `DebugController` 杈撳嚭鐨� `cpu_step` 杞�崲涓哄� `cpu_halt` 鐨勪复鏃堕噴鏀撅紝浣跨幇鏈� `cpu_top` 鎺ュ彛鑳藉�鎺ユ敹鍗曟�鎺у埗鏁堟灉銆�
- 淇�敼 `CPU_Project/CPU_Project.srcs/sources_1/new/UartRx.v`锛氫负 `clk`銆乣rst_n`銆乣rx_pin`銆乣rx_data`銆乣rx_valid` 绛� IO 绔�彛娣诲姞涓�枃娉ㄩ噴锛岃�鏄� UART 鎺ユ敹妯″潡鍚勭�鍙ｄ綔鐢ㄣ€�
- 淇�敼 `CPU_Project/CPU_Project.srcs/sources_1/new/UartTx.v`锛氫负 `clk`銆乣rst_n`銆乣tx_data`銆乣tx_start`銆乣tx_busy`銆乣tx_pin` 绛� IO 绔�彛娣诲姞涓�枃娉ㄩ噴锛岃�鏄� UART 鍙戦€佹ā鍧楀悇绔�彛浣滅敤銆�

## 2026/05/15

- 鏂板� `CPU_Project/CPU_Project.srcs/sources_1/new/char_font_rom.sv`锛氭彁渚� 8脳16 瀛楃�鐐归樀杈撳嚭锛屾牴鎹� ASCII 鐮佸拰瀛楃�鍐呴儴琛屽彿杈撳嚭瀵瑰簲鍍忕礌琛屻€�
- 鏂板� `CPU_Project/CPU_Project.srcs/sources_1/new/scan_to_ascii.sv`锛氬皢 PS/2 閿�洏鎵�弿鐮佽浆鎹�负 ASCII 瀛楃�锛屽苟蹇界暐鎸夐敭閲婃斁鐮併€�
- 淇�敼 `CPU_Project/CPU_Project.srcs/sources_1/new/vga_640x480.sv`锛氱Щ闄ゅ師褰╄壊绔栨潯鏄剧ず閫昏緫锛屾敼涓烘牴鎹� `char_ascii_code` 鏌ュ瓧绗︾偣闃靛苟杈撳嚭鐧藉瓧榛戝簳瀛楃�銆�
- 淇�敼 `CPU_Project/CPU_Project.srcs/sources_1/new/TopDebug.sv`锛氳繛鎺ラ敭鐩樻壂鎻忕爜銆丄SCII 杞�崲妯″潡鍜� VGA 瀛楃�杈撳叆锛屼娇閿�洏杈撳叆鐨勫瓧绗﹀彲鏄剧ず鍒� VGA 宸︿笂瑙掞紱鍚屾椂灏嗛《灞傚�浣嶇�鍙ｅ�榻愪负绾︽潫鏂囦欢涓�殑 `rst_n_bottom`銆�
- 淇�敼 `CPU_Project/CPU_Project.xpr`锛氬皢 `TopDebug.sv`銆乣vga_640x480.sv`銆乣char_font_rom.sv` 鍜� `scan_to_ascii.sv` 鍔犲叆 Vivado 宸ョ▼婧愭枃浠跺垪琛�紝骞跺皢缁煎悎鍜屼豢鐪熺殑椤跺眰妯″潡璁剧疆涓� `TopDebug`銆�

## 2026/05/21

- 淇�敼 `CPU_Project/CPU_Project.srcs/sources_1/new/TopDebug.sv`锛氬皢 VGA 娴嬭瘯瀛楃�涓查暱搴﹁繛鎺ヤ负 `char_length = 3`锛屼娇褰撳墠娴嬭瘯鍐呭�鍙�緭鍑� `ABC` 涓変釜瀛楃�銆�
- 淇�敼 `CPU_Project/CPU_Project.srcs/sources_1/new/vga_640x480.sv`锛氬皢瀛楃�鏁扮粍绔�彛鏀逛负浠� 0 寮€濮嬬殑鍗囧簭绱㈠紩锛岄伩鍏嶉《灞傝繛鎺ュ悗鏄剧ず椤哄簭鍙嶈浆锛涘悓鏃舵牴鎹� `char_length` 鍐冲畾瀛楃�鏄剧ず鑼冨洿锛岃秴鍑洪暱搴︾殑浣嶇疆杈撳嚭绌烘牸銆�
- 淇�敼 `CPU_Project/CPU_Project.srcs/sources_1/new/scan_to_ascii.sv`锛氬�鍔� Enter 鎵�弿鐮佽緭鍑虹殑 `enter_pulse`锛屼娇鍥炶溅鍙�Е鍙戞彁浜よ緭鍏ヨ€屼笉杩涘叆鏅�€� ASCII 瀛楃�娴併€�
- 鏂板� `CPU_Project/CPU_Project.srcs/sources_1/new/char_buffer.sv`锛氫繚瀛� VGA 瀛楃�缂撳啿鍖猴紝鏀�寔閿�洏杈撳叆銆佺粨鏋滃洖鏄惧拰鍥炶溅鎹㈣�锛屽苟杈撳嚭褰撳墠鏄剧ず闀垮害銆�
- 鏂板� `CPU_Project/CPU_Project.srcs/sources_1/new/decimal_parser.sv`锛氬湪鍥炶溅鍚庤В鏋愬綋鍓嶈緭鍏ヨ�鐨� `n A B` 涓変釜鍗佽繘鍒舵暟锛屼綔涓烘湰鍦版祴璇曡緭鍏ャ€�
- 鏂板� `CPU_Project/CPU_Project.srcs/sources_1/new/local_diff_runner.sv`锛氬疄鐜伴敭鐩�/VGA妯″紡涓嬬殑鏈�湴娴嬭瘯鐘舵€佹満锛屽啓鍏� Base+0/4/8锛岃繍琛� CPU锛屾�娴嬪畬鎴� PC 鍚庤�鍙� Base+C 缁撴灉銆�
- 鏂板� `CPU_Project/CPU_Project.srcs/sources_1/new/bcd_serializer.sv`锛氬皢 32 浣嶇粨鏋滆浆鎹�负鍗佽繘鍒� ASCII 瀛楃�涓插苟鍥炲啓鍒� VGA 瀛楃�缂撳啿鍖恒€�
- 淇�敼 `CPU_Project/CPU_Project.srcs/sources_1/new/TopDebug.sv`锛氫娇鐢� `big_switch[0]` 鍦� UART 宸�垎娴嬭瘯妯″紡鍜岄敭鐩�/VGA鏈�湴妯″紡闂村垏鎹�紝UART 妯″紡淇濇寔鎸囦护鐑у啓閫氳矾锛屾湰鍦版ā寮忔帴鍏ラ敭鐩樿В鏋愩€乺unner銆佺粨鏋滄樉绀哄拰 VGA 瀛楃�婧� mux銆�
- 淇�敼 `CPU_Project/CPU_Project.xpr`锛氬皢 `char_buffer.sv`銆乣decimal_parser.sv`銆乣local_diff_runner.sv` 鍜� `bcd_serializer.sv` 鍔犲叆 Vivado 宸ョ▼婧愭枃浠跺垪琛ㄣ€�

## 2026/05/22

- 淇�敼 `CPU_Project/CPU_Project.srcs/sources_1/new/TopDebug.sv`锛氬皢 VGA 瀛楃�瀹归噺鎸� 640脳480 涓� 8脳16 瀛楃�鐐归樀璁剧疆涓� 80 鍒� 脳 30 琛屽叡 2400 涓�瓧绗︼紱绉婚櫎鍥哄畾 `ABC` 娴嬭瘯杈撳嚭锛屾敼涓哄皢 PS/2 閿�洏杞�崲鍑虹殑鏈夋晥瀛楃�鎸夐『搴忓啓鍏� VGA 瀛楃�缂撳啿鍖恒€�
- 淇�敼 `CPU_Project/CPU_Project.srcs/sources_1/new/TopDebug.sv`锛氬綋 VGA 瀛楃�缂撳啿鍖哄啓婊℃椂锛屼涪寮冪�涓€琛� 80 涓�瓧绗︼紝灏嗗墿浣欏唴瀹规暣浣撲笂绉讳竴琛岋紝骞舵妸鏂拌緭鍏ュ瓧绗﹀啓鍒版渶鍚庝竴琛屽紑澶达紝鍚庣画瀛楃�缁х画椤哄簭鏄剧ず銆�
- 淇�敼 `CPU_Project/CPU_Project.srcs/sources_1/new/TopDebug.sv`锛氬皢鏁村睆瀛楃�鎼�Щ鏀逛负鐜�舰琛岀紦鍐诧紝閫氳繃 `top_row` 鏄犲皠鏄剧ず琛岋紝閬垮厤姣忔�婊氬睆澶嶅埗 2400 涓�瓧绗﹀�鑷� LUT 瓒呴噺銆�
- 淇�敼 `CPU_Project/CPU_Project.srcs/sources_1/new/vga_640x480.sv`锛氬皢 VGA 瀛楃�璇诲彇鏀逛负杈撳嚭褰撳墠瀛楃�琛屽垪绱㈠紩銆佽緭鍏ュ崟涓�瓧绗� ASCII锛岄厤鍚堥《灞傜幆褰㈢紦鍐叉寜闇€璇诲彇瀛楃�銆�
- 淇�敼 `CPU_Project/CPU_Project.xpr`锛氱Щ闄ゅ凡涓嶅瓨鍦ㄧ殑 `bcd_serializer.sv`銆乣char_buffer.sv`銆乣decimal_parser.sv`銆乣local_diff_runner.sv` 鏂囦欢寮曠敤锛岄伩鍏嶆墦寮€宸ョ▼鏃舵姤鎵句笉鍒版枃浠躲€�
- 淇�敼 `CPU_Project/CPU_Project.srcs/sources_1/new/ps2_keyboard.v`锛氫负 PS/2 鏃堕挓鍜屾暟鎹�嚎澧炲姞绋冲畾婊ゆ尝锛屽苟淇��鎵�弿鐮佹暟鎹�綅鎻愬彇鑼冨洿涓烘暟鎹�綅 `shift_reg[9:2]`锛岄伩鍏嶆帴鏀跺埌鐨勬壂鎻忕爜鏁翠綋閿欎綅銆�
- 淇�敼 `CPU_Project/CPU_Project.srcs/sources_1/new/scan_to_ascii.sv`锛氭牴鎹� PS/2 Scan Code Set 2 甯哥敤閿�〃琛ュ叏骞朵慨姝ｅ瓧绗︽槧灏勶紝鍚屾椂澧炲姞鎸夐敭鎸変笅鐘舵€佽�褰曪紝蹇界暐闀挎寜閲嶅� make code锛岀洿鍒版敹鍒� break code 鍚庢墠鍏佽�鍐嶆�杈撳嚭鍚屼竴鎸夐敭銆�
- 淇�敼 `CPU_Project/CPU_Project.srcs/sources_1/new/scan_to_ascii.sv`锛氬皢 Enter 鎵�弿鐮� `5A` 杞�崲涓烘崲琛屾帶鍒跺瓧绗� `0x0A`锛屼娇椤跺眰鍙�互鍖哄垎鏅�€氬瓧绗﹀拰鍥炶溅鎹㈣�銆�
- 淇�敼 `CPU_Project/CPU_Project.srcs/sources_1/new/TopDebug.sv`锛氬彇娑堝�绌烘牸瀛楃�鐨勮繃婊わ紝绌烘牸浼氬崰鐢ㄤ竴涓� VGA 瀛楃�浣嶇疆浣嗘樉绀轰负绌虹櫧銆�
- 淇�敼 `CPU_Project/CPU_Project.srcs/sources_1/new/TopDebug.sv`锛氭柊澧炴瘡琛屾湁鏁堥暱搴﹁�褰曪紝Enter 浼氬皢鍐欏叆浣嶇疆绉诲姩鍒颁笅涓€琛岃�棣栵紱鍦ㄦ渶鍚庝竴琛屽洖杞︽垨鑷�姩鎹㈣�鏃堕€氳繃鐜�舰琛岀紦鍐叉粴鍔ㄥ埌涓嬩竴琛屻€�
- 淇�敼 `CPU_Project/CPU_Project.srcs/sources_1/new/scan_to_ascii.sv`锛氬皢 Backspace 鎵�弿鐮� `66` 杞�崲涓洪€€鏍兼帶鍒跺瓧绗� `0x08`銆�
- 淇�敼 `CPU_Project/CPU_Project.srcs/sources_1/new/TopDebug.sv`锛氬�鍔犻€€鏍煎�鐞嗛€昏緫锛屾櫘閫氫綅缃�€€鏍间細鍑忓皯褰撳墠琛屾湁鏁堥暱搴﹀苟鍥為€€涓€鍒楋紝琛岄�閫€鏍间細鍥炲埌涓婁竴琛屾湯灏惧苟鍒犻櫎涓婁竴琛屾渶鍚庝竴涓�瓧绗︺€�
- 鏂板� `CPU_Project/CPU_Project.srcs/sources_1/new/line_decimal_parser.sv`锛氬湪閿�洏鍥炶溅鍚庨€愬瓧绗﹁В鏋愬綋鍓嶈緭鍏ヨ�鐨� `n A B` 涓変釜鍗佽繘鍒舵暟锛岃緭鍑虹粰鏈�湴 CPU runner 浣跨敤銆�
- 鏂板� `CPU_Project/CPU_Project.srcs/sources_1/new/local_diff_runner.sv`锛氬疄鐜伴敭鐩樿Е鍙戠殑 CPU 杩愯�鎺у埗鐘舵€佹満锛岃礋璐ｅ�浣� CPU銆佸啓鍏� DMem 杈撳叆銆佽�鍙栨眹缂栫▼搴忓啓鍏ョ殑 `x4/tp` 涓� done 鍦板潃銆佺瓑寰呯▼搴忓畬鎴愬苟璇诲彇 Base+C 缁撴灉銆�
- 鏂板� `CPU_Project/CPU_Project.srcs/sources_1/new/bcd_serializer.sv`锛氬皢鏈�湴 runner 璇诲彇鍒扮殑 32 浣嶇粨鏋滆浆鎹�负鍗佽繘鍒� ASCII锛屽苟鍥炲啓鍒� VGA 鏄剧ず缂撳啿鍖恒€�
- 淇�敼 `CPU_Project/CPU_Project.srcs/sources_1/new/TopDebug.sv`锛氫繚鐣� UART 瀵规寚浠ゅ瓨鍌ㄥ櫒鐨勭儳鍐欓€氳矾锛屼絾 CPU 杩愯�鎺у埗銆佸瘎瀛樺櫒璇诲彇鍜屾暟鎹�瓨鍌ㄥ櫒 debug 璁块棶鏀逛负鐢遍敭鐩樿Е鍙戠殑鏈�湴 runner 椹卞姩锛涜緭鍏ヨ�鎸夊洖杞﹁В鏋愬苟鍦� VGA 涓婃樉绀虹粨鏋溿€�
- 淇�敼 `CPU_Project/CPU_Project.xpr`锛氬姞鍏� `line_decimal_parser.sv`銆乣local_diff_runner.sv` 鍜� `bcd_serializer.sv` 鍒� Vivado 宸ョ▼婧愭枃浠跺垪琛ㄣ€�
- 閲嶅懡鍚嶅苟淇�敼 `CPU_Project/CPU_Project.srcs/sources_1/new/line_hex_parser.sv`锛氬皢閿�洏杈撳叆琛屼粠鍗佽繘鍒惰В鏋愭敼涓哄崄鍏�繘鍒惰В鏋愶紝杈撳叆鏍煎紡浠嶄负 `n A B` 涓夋�绌烘牸鍒嗛殧瀛楁�锛屾瘡娈垫渶澶� 8 涓�崄鍏�繘鍒跺瓧绗︼紝閫氳繃绉讳綅鎷兼帴鐢熸垚 32 浣嶅弬鏁帮紝閬垮厤鍗佽繘鍒朵箻 10 閫昏緫瀵艰嚧缁煎悎澶嶆潅銆�
- 閲嶅懡鍚嶅苟淇�敼 `CPU_Project/CPU_Project.srcs/sources_1/new/hex_serializer.sv`锛氬皢鏈�湴 runner 缁撴灉浠庡崄杩涘埗 BCD 鍥炴樉鏀逛负鍗佸叚杩涘埗 ASCII 鍥炴樉锛岃緭鍑烘牸寮忎负 ` = 0x...`锛岄€氳繃 nibble 閫夋嫨鐢熸垚瀛楃�锛岄伩鍏嶉櫎浠� 10 鍜屽彇妯￠€昏緫銆�
- 淇�敼 `CPU_Project/CPU_Project.srcs/sources_1/new/TopDebug.sv`锛氭妸褰撳墠琛岃В鏋愭ā鍧楀疄渚嬩粠 `line_decimal_parser` 鏀逛负 `line_hex_parser`锛屾妸缁撴灉鍥炴樉妯″潡浠� `bcd_serializer` 鏀逛负 `hex_serializer`锛屼娇閿�洏鏈�湴娴嬭瘯娴佺▼缁熶竴浣跨敤鍗佸叚杩涘埗杈撳叆鍜屽崄鍏�繘鍒惰緭鍑恒€�
- 淇�敼 `CPU_Project/CPU_Project.xpr`锛氬皢宸ョ▼婧愭枃浠跺紩鐢ㄤ粠 `line_decimal_parser.sv`銆乣bcd_serializer.sv` 鏇挎崲涓� `line_hex_parser.sv`銆乣hex_serializer.sv`锛屽苟绉婚櫎鏃ф枃浠剁殑鑷�姩绂佺敤寮曠敤銆�
- 淇�敼 `plan.md`锛氬皢閿�洏/VGA 鏈�湴娴嬭瘯璁″垝鏇存柊涓哄崄鍏�繘鍒惰緭鍏ョ増鏈�紝鏄庣‘杈撳叆鏍煎紡銆佺粨鏋滄樉绀烘牸寮忓拰涓嶅啀浣跨敤鍗佽繘鍒朵箻闄ょ‖浠堕€昏緫銆�
- 淇�敼 `CPU_Project/CPU_Project.srcs/sources_1/new/TopDebug.sv`锛氫负澶栭儴澶嶄綅澧炲姞 100MHz 涓绘椂閽熷煙鍚屾�閲婃斁閫昏緫锛屾寜涓嬪�浣嶆椂浠嶅紓姝ユ媺浣庯紝閲婃斁鏃堕伩鍏嶄笉鍚屾ā鍧楀湪涓嶅悓鏃跺埢鑴辩�澶嶄綅瀵艰嚧 VGA 鐘舵€佷笉绋冲畾銆�
- 淇�敼 `CPU_Project/CPU_Project.srcs/sources_1/new/TopDebug.sv`锛歏GA 鎺у埗鍣ㄦ敼鎺� 100MHz 涓绘椂閽燂紝涓嶅啀浣跨敤閫昏緫鍒嗛�寰楀埌鐨� `cpu_clk` 浣滀负 VGA 鏃堕挓锛涘悓鏃朵负 VGA 瀛楃�璇诲彇澧炲姞鍦板潃瀵勫瓨鍜屽瓧绗﹀瘎瀛橈紝闄嶄綆瀛楃�缂撳啿鍒板儚绱犺緭鍑虹殑缁勫悎璺�緞闀垮害銆�
- 淇�敼 `CPU_Project/CPU_Project.srcs/sources_1/new/vga_640x480.sv`锛氬湪妯″潡鍐呴儴鐢� 2 浣嶈�鏁板櫒浜х敓 25MHz 鍍忕礌浣胯兘锛屾按骞�/鍨傜洿璁℃暟鍣ㄥ彧鍦ㄥ儚绱犱娇鑳芥椂鍓嶈繘锛屽苟灏� `vga_hsync`銆乣vga_vsync` 鍜� RGB 棰滆壊淇″彿鏀逛负瀵勫瓨杈撳嚭锛屽噺灏戞澘涓� VGA 鍚屾�淇″彿姣涘埡銆�
- 淇�敼 `CPU_Project/CPU_Project.srcs/constrs_1/TopDebug.xdc`锛氫负 `clk` 澧炲姞 100MHz `create_clock` 绾︽潫锛屼娇 Vivado 鎸夌湡瀹炰富鏃堕挓浼樺寲 VGA 鍜岄《灞傛椂搴忚矾寰勩€�
- 淇�敼 `CPU_Project/CPU_Project.srcs/sources_1/new/char_font_rom.sv`锛氳ˉ鍏� ASCII `=` 鐨勭偣闃靛瓧褰�紝閬垮厤 `hex_serializer` 杈撳嚭缁撴灉鍓嶇紑涓�殑绛夊彿钀藉叆榛樿�瀛楀舰鑰屽湪 VGA 涓婃樉绀烘垚闂�彿銆�
- 淇�敼 `CPU_Project/CPU_Project.srcs/sources_1/new/TopDebug.sv`锛氫娇鐢� `big_switch[0]` 浣滀负妯″紡閫夋嫨杈撳叆锛岀粡 100MHz 涓绘椂閽熷弻瑙﹀彂鍚屾�鍚庯紝鍦� UART 宸�垎娴嬭瘯妯″紡鍜岄敭鐩�/VGA 鏈�湴妯″紡涔嬮棿鍒囨崲 CPU 杩愯�鎺у埗銆佸瘎瀛樺櫒 debug 鍦板潃鍜屾暟鎹�瓨鍌ㄥ櫒 debug 璁块棶閫氳矾銆�
- 淇�敼 `CPU_Project/CPU_Project.srcs/sources_1/new/TopDebug.sv`锛氫繚鐣欐寚浠ゅ瓨鍌ㄥ櫒 debug 鐑у啓閫氳矾濮嬬粓鐢� UART 椹卞姩锛涙湰鍦� runner 鐨勫惎鍔ㄦ潯浠跺�鍔� `local_mode` 闂ㄦ帶锛岄伩鍏� UART 妯″紡涓嬮敭鐩樺洖杞︽姠鍗� CPU debug 鎺у埗銆�
- 淇�敼 `CPU_Project/CPU_Project.srcs/sources_1/new/TopDebug.sv`锛氬皢 `big_led[3]` 鏀逛负妯″紡鎸囩ず鐏�紝浣庣數骞宠〃绀� UART 宸�垎娴嬭瘯妯″紡锛岄珮鐢靛钩琛ㄧず閿�洏/VGA 鏈�湴妯″紡锛屽悓鏃朵繚鐣� `small_led[7:0]` 鏄剧ず閿�洏鎵�弿鐮侊紝骞剁Щ闄ゅ師 `scan_seen` 璋冭瘯瀵勫瓨鍣ㄣ€�
- 淇�敼 `CPU_Project/CPU_Project.srcs/constrs_1/TopDebug.xdc`锛氱Щ闄ゆ棫鐨勭嫭绔� `mode_switch` 绾︽潫锛屾敼涓轰娇鐢ㄥ凡鏈� `big_switch[0]` 绠¤剼浣滀负妯″紡閫夋嫨杈撳叆銆�
- 淇�敼 `CPU_Project/CPU_Project.srcs/sources_1/new/TopDebug.sv`锛氬皢 2400脳8 鐨� VGA 瀛楃�缂撳啿 `vga_chars` 浠庡己鍒� distributed RAM 鏀逛负 block RAM锛屽噺灏� Slice LUT 鍗犵敤銆�
- 淇�敼 `CPU_Project/CPU_Project.srcs/sources_1/new/TopDebug.sv`锛氭柊澧炲綋鍓嶉敭鐩樿緭鍏ヨ�鐨勫皬缂撳啿 `input_line_chars`锛屽洖杞︽椂鐢ㄨ�缂撳啿瑙﹀彂 `line_hex_parser`锛岄伩鍏嶈В鏋愬櫒鍐嶇粍鍚堣�鍙栨暣灞� VGA 瀛楃�缂撳啿锛屼娇澶х紦鍐插彲浠ユ帹鏂�负 BRAM銆�
- 淇�敼 `CPU_Project/CPU_Project.srcs/sources_1/new/TopDebug.sv`锛氬湪 UART 宸�垎娴嬭瘯妯″紡涓嬶紝VGA 涓嶅啀璇诲彇閿�洏瀛楃�缂撳啿锛岃€屾槸鍦ㄧ�涓€琛屽浐瀹氳緭鍑� `UART MODE`锛屽叾浣欎綅缃�樉绀虹┖鏍笺€�
- 修改 `CPU_Project/CPU_Project.srcs/sources_1/new/TopDebug.sv`：将 VGA 字符容量按 640x480 下 8x16 字符点阵设置为 80 列 x 30 行共 2400 个字符；移除固定 `ABC` 测试输出，改为将 PS/2 键盘转换出的有效字符按顺序写入 VGA 字符缓冲区。
- 修改 `CPU_Project/CPU_Project.srcs/sources_1/new/TopDebug.sv`：当 VGA 字符缓冲区写满时，丢弃第一行 80 个字符，将剩余内容整体上移一行，并把新输入字符写到最后一行开头，后续字符继续顺序显示。
- 修改 `CPU_Project/CPU_Project.srcs/sources_1/new/TopDebug.sv`：将整屏字符搬移改为环形行缓冲，通过 `top_row` 映射显示行，避免每次滚屏复制 2400 个字符导致 LUT 超量。
- 修改 `CPU_Project/CPU_Project.srcs/sources_1/new/vga_640x480.sv`：将 VGA 字符读取改为输出当前字符行列索引、输入单字符 ASCII，配合顶层环形缓冲按需读取字符。
- 修改 `CPU_Project/CPU_Project.xpr`：移除已不存在的 `bcd_serializer.sv`、`char_buffer.sv`、`decimal_parser.sv`、`local_diff_runner.sv` 文件引用，避免打开工程时报找不到文件。
- 修改 `CPU_Project/CPU_Project.srcs/sources_1/new/ps2_keyboard.v`：为 PS/2 时钟和数据线增加稳定滤波，并修正扫描码数据位提取范围为数据位 `shift_reg[9:2]`，避免接收到的扫描码整体错位。
- 修改 `CPU_Project/CPU_Project.srcs/sources_1/new/scan_to_ascii.sv`：根据 PS/2 Scan Code Set 2 常用键表补全并修正字符映射，同时增加按键按下状态记录，忽略长按重复 make code，直到收到 break code 后才允许再次输出同一按键。
- 修改 `CPU_Project/CPU_Project.srcs/sources_1/new/scan_to_ascii.sv`：将 Enter 扫描码 `5A` 转换为换行控制字符 `0x0A`，使顶层可以区分常规字符和回车换行。
- 修改 `CPU_Project/CPU_Project.srcs/sources_1/new/TopDebug.sv`：取消对空格字符的过滤，空格会占用一个 VGA 字符位置但显示为空白。
- 修改 `CPU_Project/CPU_Project.srcs/sources_1/new/TopDebug.sv`：新增每行有效长度记录，Enter 会将写入位置移动到下一行首；在最后一行回车或自动换行时通过环形行缓冲滚动到下一行。
- 修改 `CPU_Project/CPU_Project.srcs/sources_1/new/scan_to_ascii.sv`：将 Backspace 扫描码 `66` 转换为退格控制字符 `0x08`。
- 修改 `CPU_Project/CPU_Project.srcs/sources_1/new/TopDebug.sv`：添加退格处理逻辑，普通位置退格会减少当前行有效长度并回退一列，行首退格会回到上一行末尾并删除上一行最后一个字符。
- 新增 `CPU_Project/CPU_Project.srcs/sources_1/new/line_decimal_parser.sv`：在键盘回车后逐字符解析当前输入行的 `n A B` 三个十进制数，输出给本地 CPU runner 使用。
- 新增 `CPU_Project/CPU_Project.srcs/sources_1/new/local_diff_runner.sv`：实现键盘触发的 CPU 运行控制状态机，负责复位 CPU、写入 DMem 输入、读取汇编程序写入的 `x4/tp` 处 done 地址、等待程序完成并读取 Base+C 结果。
- 新增 `CPU_Project/CPU_Project.srcs/sources_1/new/bcd_serializer.sv`：将本地 runner 读取到的 32 位结果转换为十进制 ASCII，并回写到 VGA 显示缓冲区。
- 修改 `CPU_Project/CPU_Project.srcs/sources_1/new/TopDebug.sv`：保留 UART 对指令存储器的烧写通路，但 CPU 运行控制、寄存器读取和数据存储器 debug 访问改为由键盘触发的本地 runner 驱动；输入行按回车解析并在 VGA 上显示结果。
- 修改 `CPU_Project/CPU_Project.xpr`：加入 `line_decimal_parser.sv`、`local_diff_runner.sv` 和 `bcd_serializer.sv` 到 Vivado 工程源文件列表。
- 重命名并修改 `CPU_Project/CPU_Project.srcs/sources_1/new/line_hex_parser.sv`：将键盘输入行从十进制解析改为十六进制解析，输入格式仍为 `n A B` 三个空格分隔字符，每段最多 8 个十六进制字符，通过移位拼接生成 32 位参数，避免十进制乘 10 逻辑导致综合复杂。
- 重命名并修改 `CPU_Project/CPU_Project.srcs/sources_1/new/hex_serializer.sv`：将本地 runner 结果从十进制 BCD 回显改为十六进制 ASCII 回显，输出格式为 ` = 0x...`，通过 nibble 选择生成字符，避免除以 10 和取模逻辑。
- 修改 `CPU_Project/CPU_Project.srcs/sources_1/new/TopDebug.sv`：把当前行解析模块实例从 `line_decimal_parser` 改为 `line_hex_parser`，把结果回显模块从 `bcd_serializer` 改为 `hex_serializer`，使键盘本地测试流程统一使用十六进制输入和十六进制输出。
- 修改 `CPU_Project/CPU_Project.xpr`：将工程源文件引用从 `line_decimal_parser.sv`、`bcd_serializer.sv` 替换为 `line_hex_parser.sv`、`hex_serializer.sv`，并移除旧文件的自动禁用引用。
- 修改 `plan.md`：将键盘/VGA本地测试计划更新为十六进制输入版本，明确输入格式、结果显示格式和不再使用十进制乘除硬件逻辑。
- 修改 `CPU_Project/CPU_Project.srcs/sources_1/new/TopDebug.sv`：为外部复位增加 100MHz 主时钟域同步释放逻辑，按下复位时仍异步拉低，释放时避免不同模块在不同时刻脱离复位导致 VGA 状态不稳定。
- 修改 `CPU_Project/CPU_Project.srcs/sources_1/new/TopDebug.sv`：VGA 控制器改接 100MHz 主时钟，不再使用逻辑分频得到的 `cpu_clk` 作为 VGA 时钟；同时为 VGA 字符读取增加地址寄存和字符寄存，降低字符缓冲到像素输出的组合路径长度。
- 修改 `CPU_Project/CPU_Project.srcs/sources_1/new/vga_640x480.sv`：在模块内部用 2 位计数器产生 25MHz 像素使能，水平/垂直计数器只在像素使能时前进，并把 `vga_hsync`、`vga_vsync` 和 RGB 颜色信号改为寄存输出，减少板上 VGA 同步信号毛刺。
- 修改 `CPU_Project/CPU_Project.srcs/constrs_1/TopDebug.xdc`：为 `clk` 增加 100MHz `create_clock` 约束，使 Vivado 按真实主时钟优化 VGA 和顶层时序路径。
- 修改 `CPU_Project/CPU_Project.srcs/sources_1/new/char_font_rom.sv`：补全 ASCII `=` 的点阵字形，避免 `hex_serializer` 输出结果前缀中的等号落入默认字形而在 VGA 上显示成问号。
- 修改 `CPU_Project/CPU_Project.srcs/sources_1/new/TopDebug.sv`：使用 `big_switch[0]` 作为模式选择输入，经 100MHz 主时钟双触发同步后，在 UART 差分测试模式和键盘/VGA 本地模式之间切换 CPU 运行控制、寄存器 debug 地址和数据存储器 debug 访问通路。
- 修改 `CPU_Project/CPU_Project.srcs/sources_1/new/TopDebug.sv`：保留指令存储器 debug 烧写通路始终用 UART 驱动；本地 runner 的启动条件增加 `local_mode` 门控，避免 UART 模式下键盘回车抢占 CPU debug 控制。
- 修改 `CPU_Project/CPU_Project.srcs/sources_1/new/TopDebug.sv`：将 `big_led[3]` 改为模式指示灯，低电平表示 UART 差分测试模式，高电平表示键盘/VGA 本地模式，同时保留 `small_led[7:0]` 显示键盘扫描码，并移除原 `scan_seen` 调试寄存器。
- 修改 `CPU_Project/CPU_Project.srcs/constrs_1/TopDebug.xdc`：移除旧的独立 `mode_switch` 约束，改为使用已有 `big_switch[0]` 管脚作为模式选择输入。
- 修改 `CPU_Project/CPU_Project.srcs/sources_1/new/TopDebug.sv`：将 2400x8 的 VGA 字符缓冲 `vga_chars` 从强制 distributed RAM 改为 block RAM，减小 Slice LUT 占用。
- 修改 `CPU_Project/CPU_Project.srcs/sources_1/new/TopDebug.sv`：新增当前键盘输入行的小缓冲 `input_line_chars`，回车时用该缓冲触发 `line_hex_parser`，避免解析器再组合读取整屏 VGA 字符缓冲，使大缓冲可以推断为 BRAM。
- 修改 `CPU_Project/CPU_Project.srcs/sources_1/new/TopDebug.sv`：在 UART 差分测试模式下，VGA 不再读取键盘字符缓冲，而是在第一行固定输出 `UART MODE`，其余位置显示空格。
- 修改 `CPU_Project/CPU_Project.srcs/sources_1/new/IFetch.v`：将 debug PC 输出从取指阶段的 `fetch_pc` 改为当前执行指令对应的 `inst_pc`，避免串口差分测试工具或本地 runner 在分支/跳转预取经过 done 地址时过早判断程序完成。
- 修改 `CPU_Project/CPU_Project.srcs/sources_1/new/local_diff_runner.sv`：由于 `dbg_pc` 已改为执行 PC，本地 runner 不再给 `x4/tp` 中的 done 地址额外加 4，同时把 done 后稳定等待从 16 个 100MHz 周期增加到 64 个周期，确保 Base+C 结果写入后再读取。
- 修改 `CPU_Project/CPU_Project.srcs/sources_1/new/local_diff_runner.sv`：在写完真实 `n/A/B` 后增加第二次 CPU reset，再释放 CPU 从 init 重新读取真实 `n`，避免 CPU 被 halt 在 wait_loop 分支后的错误位置时继续使用旧 sentinel，导致 case=1 落到默认 done 输出 0。

## 2026/05/27

- 修改 CPU_Project/CPU_Project.srcs/sources_1/new/TopDebug.sv： cpu_sel 加双端口控，未选中的 CPU 强制 halt/reset 并关闭指令/数据存储器 debug 口，被选中的 CPU 与 CPU 同时工作

- 修改 `CPU_Project/CPU_Project.srcs/sources_1/new/DataMem.sv`：将 DataMem 从组合读改为同步双端口 BRAM。Port A 为 CPU 读写端口，Port B 为 debug 读写端口，两端口均为寄存器输出（延迟一拍）。内部对 `load_funct3` 和 `addr[1:0]` 打一拍，保证 byte/half 扩展正确。Debug 端口采用 write-first 语义（写后立即可读）。CPU 写在 debug 期间被禁止。
- 修改 `CPU_Project/CPU_Project.srcs/sources_1/new/CPU_top.sv`：单周期 CPU 增加 `load_pending` 两拍执行机制。load 指令第 1 拍送地址并冻结 PC/写回，第 2 拍 BRAM 数据有效后写回寄存器。保存 `load_rd` 和 `load_RegWrite` 用于延迟写回。`gated_RegWrite`/`gated_MemWrite` 加入 `load_pending` 门控。IFetch 的 `cpu_halt` 加入 `load_freeze` 信号。
- 修改 `CPU_Project/CPU_Project.srcs/sources_1/new/CPU_top_pipeline.sv`：流水线 CPU 增加 `mem_wait` 信号，load 在 MEM 阶段停一拍等 BRAM 数据。`mem_wait` 合入 `global_stall`，冻结 IF/ID、ID/EX；EX/MEM 在 `mem_wait` 期间保持不变；MEM/WB 在 `mem_wait` 时插入气泡。`EX_MEM_MemWrite` 在 `mem_wait` 期间被禁止以避免重复写入。接收运行与调试流量，避免两个 CPU 同时活动。

## 2026/05/28

- 新增 `CPU_Project/CPU_Project.srcs/sim/CPU_jal_jalr_tb.sv`：增加了一个专门测试 `jal` + `jalr` 的极简仿真测试平台。该测试平台同时实例化了单周期 CPU（`cpu_top`）与流水线 CPU（`cpu_top_pipeline`），并在复位后向它们的指令存储器写入极简的 `jal` 与 `jalr` 测试程序，逐个周期在控制台打印 PC、`x1`(ra)、`x6`、`x7`、`x19` 寄存器值，便于在仿真中波形观测和控制台调试，排查分支跳转与流水线刷新/气泡的时序问题。

## 2026/05/29

- 修改 `CPU_Project/CPU_Project.srcs/sources_1/new/TopDebug.sv`：在键盘/VGA 本地模式按下 Enter 时锁存当前选中 CPU 的 `cycle_count`，并把 runner 完成时的 `cycle_count` 差值传给结果回显模块，用于统计本次 VGA 输入触发后的 CPU 时钟数。
- 修改 `CPU_Project/CPU_Project.srcs/sources_1/new/hex_serializer.sv`：在原有 ` = 0x...` 答案后追加 ` CYC=0x...`，以十六进制显示本次运行的 cycle_count 差值，便于对比单周期 CPU 和流水线 CPU 的时钟数。
- 修正 `CPU_Project/CPU_Project.srcs/sources_1/new/TopDebug.sv`：取消按 Enter 时保存复位前 `cycle_count` 再与完成时计数相减的逻辑，改为直接显示 runner 最后一次复位后当前选中 CPU 的 `cycle_count`，避免 CPU reset 清零后无符号减法下溢导致 VGA 显示 `0xfffffff6`、`0xfffffffd` 等异常周期数。
- 修改 `CPU_Project/CPU_Project.srcs/sources_1/new/ClockDivider.sv`：将分频计数器位宽改为根据 `period` 自动计算，并用明确的半周期计数翻转 `clk_out`，避免固定 4 位计数和事件控制写法在调整分频参数时引入不稳定。

## 2026/05/30

- 修改 `CPU_Project/CPU_Project.srcs/sources_1/new/CPU_top_pipeline.sv`：将流水线 CPU 的 `dbg_pc` 从取指阶段 PC 改为执行阶段 `ID_EX_pc`，避免本地 runner 在 `done` 标签刚被取指、但 `done` 内的结果写回尚未执行时提前判定完成。
- 修改 `CPU_Project/CPU_Project.srcs/sources_1/new/local_diff_runner.sv`：将读取 `x4/tp` 中 `done` 地址前的预热时间从 64 个 100MHz 周期增加到 256 个周期，降低流水线尚未完成 `la x4, done` 时读取到不稳定 done 地址的概率。
- 修改 `CPU_Project/CPU_Project.srcs/sources_1/new/local_diff_runner.sv`：真实运行阶段不再依赖 `dbg_pc == done` 判断完成，而是让 CPU 运行一小段后暂停，通过 debug 端口读取 Base+0；只有读到汇编 `done` 中写回的 `0xFFFFFFFF` 握手标志后，才读取 Base+0xC 的结果，避免 `done` 标签 PC 早到但结果 store 尚未完成时 VGA 随机显示 0。
- 新增 `CPU_Project/CPU_Project.srcs/sources_1/new/seq_multiplier.sv`：将乘法器实现为逐位移位加法的多周期结构，保留 `start/busy/done` 接口，避免组合乘法阵列消耗大量 LUT。
- 新增 `CPU_Project/CPU_Project.srcs/sources_1/new/seq_divider.sv`：将除法器实现为逐位 restoring division 的多周期结构，支持有符号 `DIV` 的除 0 和溢出语义，避免组合除法网格导致 LUT 超量。
- 修改 `CPU_Project/CPU_Project.srcs/sources_1/new/ALU.sv`：为乘除法锁存操作数并等待 `done` 后再输出结果，同时把 `SRA/SRAI` 的有符号右移拆成独立 signed 线网，避免被当作逻辑右移。
- 修改 `CPU_Project/CPU_Project.srcs/sources_1/new/CPU_top.sv`：单周期 CPU 增加 `long_active/long_wait` 控制，MUL/DIV 启动和 busy 期间冻结 PC 与写回，完成后再提交结果。
- 修改 `CPU_Project/CPU_Project.srcs/sources_1/new/CPU_top_pipeline.sv`：流水线 EX 阶段增加乘除法长周期停顿，启动拍和 busy 期间冻结 IF/ID、ID/EX、EX/MEM、MEM/WB，避免旧结果进入后级。
- 修改 `CPU_Project/CPU_Project.xpr`：将 `seq_multiplier.sv` 和 `seq_divider.sv` 加入 Vivado 工程源文件列表，保证综合时能解析 ALU 的乘除法子模块。
- 新增 `CPU_Project/CPU_Project.srcs/sim/CPU_mul_div_tb.sv`：增加乘除法定向仿真，覆盖 `mul`、`div`、除 0、溢出以及乘除法结果紧邻使用的流水线依赖场景。
- 新增 `CPU_Project/CPU_Project.srcs/sim/batch_hazard_cases.S`：提供满足 Base+0/4/8 输入、Base+C 输出约定的 batch 汇编测试程序，覆盖 ALU RAW、load-use、分支跳转和循环控制 hazard。
- 新增 `CPU_Project/CPU_Project.srcs/sim/batch_hazard_cases.hex`：提供上述汇编测试程序对应的一行一条 32 位指令 hex，便于通过 UART 直接加载到指令存储器。

