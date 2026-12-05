import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart' hide TextDirection;
import '../utils/theme.dart';

class CurrencyInputFormatter extends TextInputFormatter {

  final String currency;



  CurrencyInputFormatter({required this.currency});



  @override

  TextEditingValue formatEditUpdate(

      TextEditingValue oldValue, TextEditingValue newValue) {

    if (newValue.text.isEmpty) {

      return newValue;

    }



    final cleanText = newValue.text.replaceAll(RegExp(r'[^\d]'), '');

    if (cleanText.isEmpty) {

      return newValue.copyWith(

        text: '',

        selection: const TextSelection.collapsed(offset: 0),

      );

    }



    final double value = double.tryParse(cleanText) ?? 0;

    final formatter = currency == 'USD'

        ? NumberFormat.decimalPattern('en_US')

        : NumberFormat.decimalPattern('id_ID');



    final String formattedText = formatter.format(value);



    return newValue.copyWith(

      text: formattedText,

      selection: TextSelection.collapsed(offset: formattedText.length),

    );

  }

}

class DateTextFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    final text = newValue.text;
    if (newValue.selection.baseOffset < oldValue.selection.baseOffset) {
      return newValue;
    }
    final clean = text.replaceAll(RegExp(r'[^\d]'), '');
    var formatted = '';
    
    var len = clean.length;
    if (len > 8) len = 8;
    
    for (int i = 0; i < len; i++) {
      if (i == 2 || i == 4) {
        formatted += '/';
      }
      formatted += clean[i];
    }
    
    return newValue.copyWith(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

class CustomDatePickerDialog extends StatefulWidget {
  final DateTime initialDate;
  final DateTime firstDate;
  final DateTime lastDate;
  final bool isDark;
  final String appLanguage;

  const CustomDatePickerDialog({
    super.key,
    required this.initialDate,
    required this.firstDate,
    required this.lastDate,
    required this.isDark,
    required this.appLanguage,
  });

  @override
  State<CustomDatePickerDialog> createState() => _CustomDatePickerDialogState();
}

class _CustomDatePickerDialogState extends State<CustomDatePickerDialog> {
  late DateTime _selectedDate;
  late int _currentMonth;
  late int _currentYear;
  bool _isTextInputMode = false;
  late TextEditingController _textCtrl;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _selectedDate = widget.initialDate;
    if (_selectedDate.isBefore(widget.firstDate)) _selectedDate = widget.firstDate;
    if (_selectedDate.isAfter(widget.lastDate)) _selectedDate = widget.lastDate;
    _currentMonth = _selectedDate.month;
    _currentYear = _selectedDate.year;
    
    final dayStr = _selectedDate.day.toString().padLeft(2, '0');
    final monthStr = _selectedDate.month.toString().padLeft(2, '0');
    _textCtrl = TextEditingController(text: "$dayStr/$monthStr/${_selectedDate.year}");
  }

  @override
  void dispose() {
    _textCtrl.dispose();
    super.dispose();
  }

  void _nextMonth() {
    setState(() {
      if (_currentMonth == 12) {
        _currentMonth = 1;
        _currentYear++;
      } else {
        _currentMonth++;
      }
    });
  }

  void _prevMonth() {
    setState(() {
      if (_currentMonth == 1) {
        _currentMonth = 12;
        _currentYear--;
      } else {
        _currentMonth--;
      }
    });
  }

  DateTime? _parseDate(String val) {
    final parts = val.split('/');
    if (parts.length != 3) return null;
    final d = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    final y = int.tryParse(parts[2]);
    if (d == null || m == null || y == null) return null;
    if (m < 1 || m > 12) return null;
    if (d < 1 || d > 31) return null;
    try {
      final dt = DateTime(y, m, d);
      if (dt.year == y && dt.month == m && dt.day == d) {
        return dt;
      }
    } catch (_) {}
    return null;
  }

  void _onOkPressed() {
    if (_isTextInputMode) {
      final dt = _parseDate(_textCtrl.text);
      if (dt == null) {
        setState(() {
          _errorMessage = widget.appLanguage == 'en' 
              ? 'Invalid date format' 
              : 'Format tanggal salah';
        });
        return;
      }
      if (dt.isBefore(widget.firstDate) || dt.isAfter(widget.lastDate)) {
        setState(() {
          _errorMessage = widget.appLanguage == 'en'
              ? 'Date out of allowed range'
              : 'Tanggal di luar batas';
        });
        return;
      }
      Navigator.pop(context, dt);
    } else {
      Navigator.pop(context, _selectedDate);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = NectarTheme(widget.isDark);
    final isEn = widget.appLanguage == 'en';
    
    final monthNamesId = ['Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni', 'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember'];
    final monthNamesEn = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];
    final monthNames = isEn ? monthNamesEn : monthNamesId;

    final weekdayLabelsId = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
    final weekdayLabelsEn = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final weekdayLabels = isEn ? weekdayLabelsEn : weekdayLabelsId;

    final firstDayOfMonth = DateTime(_currentYear, _currentMonth, 1);
    final startOffset = firstDayOfMonth.weekday - 1;
    final daysInMonth = DateTime(_currentYear, _currentMonth + 1, 0).day;

    final yearList = <int>[];
    for (int y = widget.firstDate.year; y <= widget.lastDate.year; y++) {
      yearList.add(y);
    }
    if (!yearList.contains(_currentYear)) {
      yearList.add(_currentYear);
      yearList.sort();
    }

    return Dialog(
      backgroundColor: colors.card,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Container(
        width: 340,
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              isEn ? "SELECT DATE" : "PILIH TANGGAL",
              style: GoogleFonts.outfit(
                color: colors.textSub,
                fontSize: 12,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _isTextInputMode 
                  ? (isEn ? "Manual Type" : "Ketik Manual")
                  : "${_selectedDate.day} ${monthNames[_selectedDate.month - 1]} ${_selectedDate.year}",
              style: GoogleFonts.outfit(
                color: colors.accent,
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            Divider(color: colors.border, height: 1),
            const SizedBox(height: 16),

            if (!_isTextInputMode) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    icon: Icon(Icons.chevron_left_rounded, color: colors.text),
                    onPressed: _prevMonth,
                  ),
                  Expanded(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        DropdownButtonHideUnderline(
                          child: DropdownButton<int>(
                            value: _currentMonth,
                            dropdownColor: colors.card,
                            style: GoogleFonts.outfit(color: colors.text, fontWeight: FontWeight.bold),
                            items: List.generate(12, (index) {
                              return DropdownMenuItem(
                                value: index + 1,
                                child: Text(monthNames[index]),
                              );
                            }),
                            onChanged: (val) {
                              if (val != null) {
                                setState(() {
                                  _currentMonth = val;
                                });
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        DropdownButtonHideUnderline(
                          child: DropdownButton<int>(
                            value: _currentYear,
                            dropdownColor: colors.card,
                            style: GoogleFonts.outfit(color: colors.text, fontWeight: FontWeight.bold),
                            items: yearList.map((y) {
                              return DropdownMenuItem(
                                value: y,
                                child: Text(y.toString()),
                              );
                            }).toList(),
                            onChanged: (val) {
                              if (val != null) {
                                setState(() {
                                  _currentYear = val;
                                });
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.chevron_right_rounded, color: colors.text),
                    onPressed: _nextMonth,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: weekdayLabels.map((lbl) {
                  return Container(
                    width: 36,
                    alignment: Alignment.center,
                    child: Text(
                      lbl,
                      style: GoogleFonts.outfit(
                        color: colors.textSub,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 8),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 7,
                  mainAxisSpacing: 4,
                  crossAxisSpacing: 4,
                ),
                itemCount: startOffset + daysInMonth,
                itemBuilder: (context, index) {
                  if (index < startOffset) {
                    return const SizedBox.shrink();
                  }
                  final dayNum = index - startOffset + 1;
                  final dayDate = DateTime(_currentYear, _currentMonth, dayNum);
                  
                  final isSelected = _selectedDate.year == dayDate.year &&
                      _selectedDate.month == dayDate.month &&
                      _selectedDate.day == dayDate.day;
                  
                  final isAllowed = !dayDate.isBefore(widget.firstDate) && !dayDate.isAfter(widget.lastDate);

                  return GestureDetector(
                    onTap: isAllowed ? () {
                      setState(() {
                        _selectedDate = dayDate;
                        final dayStr = _selectedDate.day.toString().padLeft(2, '0');
                        final monthStr = _selectedDate.month.toString().padLeft(2, '0');
                        _textCtrl.text = "$dayStr/$monthStr/${_selectedDate.year}";
                      });
                    } : null,
                    child: Container(
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: isSelected 
                            ? colors.accent 
                            : Colors.transparent,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        dayNum.toString(),
                        style: GoogleFonts.outfit(
                          color: isSelected 
                              ? Colors.white 
                              : (isAllowed ? colors.text : colors.textMuted),
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ] else ...[
              Text(
                isEn ? "Enter Date (DD/MM/YYYY):" : "Masukkan Tanggal (HH/BB/TTTT):",
                style: GoogleFonts.outfit(color: colors.textSub, fontSize: 14),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _textCtrl,
                keyboardType: TextInputType.number,
                inputFormatters: [DateTextFormatter()],
                style: GoogleFonts.outfit(color: colors.text),
                decoration: InputDecoration(
                  hintText: "DD/MM/YYYY",
                  hintStyle: GoogleFonts.outfit(color: colors.textMuted),
                  errorText: _errorMessage,
                  errorStyle: GoogleFonts.outfit(color: colors.red),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: colors.border),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: colors.accent, width: 2),
                  ),
                  errorBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: colors.red),
                  ),
                  focusedErrorBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: colors.red, width: 2),
                  ),
                ),
                onChanged: (_) {
                  if (_errorMessage != null) {
                    setState(() {
                      _errorMessage = null;
                    });
                  }
                },
              ),
              const SizedBox(height: 16),
            ],

            const SizedBox(height: 16),
            Row(
              children: [
                IconButton(
                  icon: Icon(
                    _isTextInputMode ? Icons.calendar_month_rounded : Icons.edit_calendar_rounded,
                    color: colors.textSub,
                  ),
                  tooltip: isEn ? "Switch input mode" : "Ubah mode input",
                  onPressed: () {
                    setState(() {
                      _isTextInputMode = !_isTextInputMode;
                      _errorMessage = null;
                    });
                  },
                ),
                const Spacer(),
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(
                    isEn ? "Cancel" : "Batal",
                    style: GoogleFonts.outfit(color: colors.textSub, fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: colors.accent,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    elevation: 0,
                  ),
                  onPressed: _onOkPressed,
                  child: Text(
                    isEn ? "OK" : "Pilih",
                    style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class CustomDateTimePickerDialog extends StatefulWidget {
  final DateTime initialDate;
  final DateTime firstDate;
  final DateTime lastDate;
  final bool isDark;
  final String appLanguage;

  const CustomDateTimePickerDialog({
    super.key,
    required this.initialDate,
    required this.firstDate,
    required this.lastDate,
    required this.isDark,
    required this.appLanguage,
  });

  @override
  State<CustomDateTimePickerDialog> createState() => _CustomDateTimePickerDialogState();
}

class _CustomDateTimePickerDialogState extends State<CustomDateTimePickerDialog> {
  late DateTime _selectedDateOnly;
  late int _selectedHour;
  late int _selectedMinute;
  late int _currentMonth;
  late int _currentYear;
  bool _isTextInputMode = false;
  late TextEditingController _textCtrl;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    final dt = widget.initialDate;
    _selectedDateOnly = DateTime(dt.year, dt.month, dt.day);
    _selectedHour = dt.hour;
    _selectedMinute = dt.minute;
    _currentMonth = _selectedDateOnly.month;
    _currentYear = _selectedDateOnly.year;
    
    final dayStr = _selectedDateOnly.day.toString().padLeft(2, '0');
    final monthStr = _selectedDateOnly.month.toString().padLeft(2, '0');
    _textCtrl = TextEditingController(text: "$dayStr/$monthStr/${_selectedDateOnly.year}");
  }

  @override
  void dispose() {
    _textCtrl.dispose();
    super.dispose();
  }

  void _nextMonth() {
    setState(() {
      if (_currentMonth == 12) {
        _currentMonth = 1;
        _currentYear++;
      } else {
        _currentMonth++;
      }
    });
  }

  void _prevMonth() {
    setState(() {
      if (_currentMonth == 1) {
        _currentMonth = 12;
        _currentYear--;
      } else {
        _currentMonth--;
      }
    });
  }

  DateTime? _parseDate(String val) {
    final parts = val.split('/');
    if (parts.length != 3) return null;
    final d = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    final y = int.tryParse(parts[2]);
    if (d == null || m == null || y == null) return null;
    if (m < 1 || m > 12) return null;
    if (d < 1 || d > 31) return null;
    try {
      final dt = DateTime(y, m, d);
      if (dt.year == y && dt.month == m && dt.day == d) {
        return dt;
      }
    } catch (_) {}
    return null;
  }

  void _onOkPressed() {
    DateTime finalDate;
    if (_isTextInputMode) {
      final dt = _parseDate(_textCtrl.text);
      if (dt == null) {
        setState(() {
          _errorMessage = widget.appLanguage == 'en' 
              ? 'Invalid date format' 
              : 'Format tanggal salah';
        });
        return;
      }
      if (dt.isBefore(widget.firstDate) || dt.isAfter(widget.lastDate)) {
        setState(() {
          _errorMessage = widget.appLanguage == 'en'
              ? 'Date out of allowed range'
              : 'Tanggal di luar batas';
        });
        return;
      }
      finalDate = DateTime(dt.year, dt.month, dt.day, _selectedHour, _selectedMinute);
    } else {
      finalDate = DateTime(_selectedDateOnly.year, _selectedDateOnly.month, _selectedDateOnly.day, _selectedHour, _selectedMinute);
    }
    Navigator.pop(context, finalDate);
  }

  @override
  Widget build(BuildContext context) {
    final colors = NectarTheme(widget.isDark);
    final isEn = widget.appLanguage == 'en';
    
    final monthNamesId = ['Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni', 'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember'];
    final monthNamesEn = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];
    final monthNames = isEn ? monthNamesEn : monthNamesId;

    final weekdayLabelsId = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
    final weekdayLabelsEn = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final weekdayLabels = isEn ? weekdayLabelsEn : weekdayLabelsId;

    final firstDayOfMonth = DateTime(_currentYear, _currentMonth, 1);
    final startOffset = firstDayOfMonth.weekday - 1;
    final daysInMonth = DateTime(_currentYear, _currentMonth + 1, 0).day;

    final yearList = <int>[];
    for (int y = widget.firstDate.year; y <= widget.lastDate.year; y++) {
      yearList.add(y);
    }
    if (!yearList.contains(_currentYear)) {
      yearList.add(_currentYear);
      yearList.sort();
    }

    return Dialog(
      backgroundColor: colors.card,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Container(
        width: 340,
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              isEn ? "SELECT DATE & TIME" : "PILIH TANGGAL & WAKTU",
              style: GoogleFonts.outfit(
                color: colors.textSub,
                fontSize: 12,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _isTextInputMode 
                  ? (isEn ? "Manual Type" : "Ketik Manual")
                  : "${_selectedDateOnly.day} ${monthNames[_selectedDateOnly.month - 1]} ${_selectedDateOnly.year} ${_selectedHour.toString().padLeft(2, '0')}:${_selectedMinute.toString().padLeft(2, '0')}",
              style: GoogleFonts.outfit(
                color: colors.accent,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Divider(color: colors.border, height: 1),
            const SizedBox(height: 12),

            if (!_isTextInputMode) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    icon: Icon(Icons.chevron_left_rounded, color: colors.text),
                    onPressed: _prevMonth,
                  ),
                  Expanded(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        DropdownButtonHideUnderline(
                          child: DropdownButton<int>(
                            value: _currentMonth,
                            dropdownColor: colors.card,
                            style: GoogleFonts.outfit(color: colors.text, fontWeight: FontWeight.bold),
                            items: List.generate(12, (index) {
                              return DropdownMenuItem(
                                value: index + 1,
                                child: Text(monthNames[index]),
                              );
                            }),
                            onChanged: (val) {
                              if (val != null) {
                                setState(() {
                                  _currentMonth = val;
                                });
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        DropdownButtonHideUnderline(
                          child: DropdownButton<int>(
                            value: _currentYear,
                            dropdownColor: colors.card,
                            style: GoogleFonts.outfit(color: colors.text, fontWeight: FontWeight.bold),
                            items: yearList.map((y) {
                              return DropdownMenuItem(
                                value: y,
                                child: Text(y.toString()),
                              );
                            }).toList(),
                            onChanged: (val) {
                              if (val != null) {
                                setState(() {
                                  _currentYear = val;
                                });
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.chevron_right_rounded, color: colors.text),
                    onPressed: _nextMonth,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: weekdayLabels.map((lbl) {
                  return Container(
                    width: 36,
                    alignment: Alignment.center,
                    child: Text(
                      lbl,
                      style: GoogleFonts.outfit(
                        color: colors.textSub,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 6),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 7,
                  mainAxisSpacing: 2,
                  crossAxisSpacing: 2,
                ),
                itemCount: startOffset + daysInMonth,
                itemBuilder: (context, index) {
                  if (index < startOffset) {
                    return const SizedBox.shrink();
                  }
                  final dayNum = index - startOffset + 1;
                  final dayDate = DateTime(_currentYear, _currentMonth, dayNum);
                  
                  final isSelected = _selectedDateOnly.year == dayDate.year &&
                      _selectedDateOnly.month == dayDate.month &&
                      _selectedDateOnly.day == dayDate.day;
                  
                  final isAllowed = !dayDate.isBefore(widget.firstDate) && !dayDate.isAfter(widget.lastDate);

                  return GestureDetector(
                    onTap: isAllowed ? () {
                      setState(() {
                        _selectedDateOnly = dayDate;
                        final dayStr = _selectedDateOnly.day.toString().padLeft(2, '0');
                        final monthStr = _selectedDateOnly.month.toString().padLeft(2, '0');
                        _textCtrl.text = "$dayStr/$monthStr/${_selectedDateOnly.year}";
                      });
                    } : null,
                    child: Container(
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: isSelected 
                            ? colors.accent 
                            : Colors.transparent,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        dayNum.toString(),
                        style: GoogleFonts.outfit(
                          color: isSelected 
                              ? Colors.white 
                              : (isAllowed ? colors.text : colors.textMuted),
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ] else ...[
              Text(
                isEn ? "Enter Date (DD/MM/YYYY):" : "Masukkan Tanggal (HH/BB/TTTT):",
                style: GoogleFonts.outfit(color: colors.textSub, fontSize: 13),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _textCtrl,
                keyboardType: TextInputType.number,
                inputFormatters: [DateTextFormatter()],
                style: GoogleFonts.outfit(color: colors.text),
                decoration: InputDecoration(
                  hintText: "DD/MM/YYYY",
                  hintStyle: GoogleFonts.outfit(color: colors.textMuted),
                  errorText: _errorMessage,
                  errorStyle: GoogleFonts.outfit(color: colors.red),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: colors.border),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: colors.accent, width: 2),
                  ),
                  errorBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: colors.red),
                  ),
                  focusedErrorBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: colors.red, width: 2),
                  ),
                ),
                onChanged: (_) {
                  if (_errorMessage != null) {
                    setState(() {
                      _errorMessage = null;
                    });
                  }
                },
              ),
            ],

            const SizedBox(height: 12),
            Divider(color: colors.border, height: 1),
            const SizedBox(height: 12),

            Row(
              children: [
                Icon(Icons.access_time_rounded, color: colors.textSub, size: 20),
                const SizedBox(width: 8),
                Text(
                  isEn ? "TIME:" : "WAKTU:",
                  style: GoogleFonts.outfit(
                    color: colors.textSub,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                    letterSpacing: 1.1,
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: colors.elevatedCard,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: colors.border),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<int>(
                      value: _selectedHour,
                      dropdownColor: colors.card,
                      style: GoogleFonts.outfit(color: colors.text, fontWeight: FontWeight.bold),
                      items: List.generate(24, (index) {
                        return DropdownMenuItem(
                          value: index,
                          child: Text(index.toString().padLeft(2, '0')),
                        );
                      }),
                      onChanged: (val) {
                        if (val != null) {
                          setState(() {
                            _selectedHour = val;
                          });
                        }
                      },
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(":", style: GoogleFonts.outfit(color: colors.text, fontWeight: FontWeight.bold)),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: colors.elevatedCard,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: colors.border),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<int>(
                      value: _selectedMinute,
                      dropdownColor: colors.card,
                      style: GoogleFonts.outfit(color: colors.text, fontWeight: FontWeight.bold),
                      items: List.generate(60, (index) {
                        return DropdownMenuItem(
                          value: index,
                          child: Text(index.toString().padLeft(2, '0')),
                        );
                      }),
                      onChanged: (val) {
                        if (val != null) {
                          setState(() {
                            _selectedMinute = val;
                          });
                        }
                      },
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),
            Row(
              children: [
                IconButton(
                  icon: Icon(
                    _isTextInputMode ? Icons.calendar_month_rounded : Icons.edit_calendar_rounded,
                    color: colors.textSub,
                  ),
                  tooltip: isEn ? "Switch input mode" : "Ubah mode input",
                  onPressed: () {
                    setState(() {
                      _isTextInputMode = !_isTextInputMode;
                      _errorMessage = null;
                    });
                  },
                ),
                const Spacer(),
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(
                    isEn ? "Cancel" : "Batal",
                    style: GoogleFonts.outfit(color: colors.textSub, fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: colors.accent,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    elevation: 0,
                  ),
                  onPressed: _onOkPressed,
                  child: Text(
                    isEn ? "OK" : "Pilih",
                    style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
