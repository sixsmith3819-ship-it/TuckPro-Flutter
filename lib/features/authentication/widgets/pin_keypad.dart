import 'package:flutter/material.dart';
import '../../../app/theme/colors.dart';

/// PIN keypad widget
/// Numeric keypad for PIN entry
class PinKeypad extends StatefulWidget {
  final Function(String) onPinChanged;
  final Function(String) onComplete;
  final int maxLength;
  final String? title;

  const PinKeypad({
    Key? key,
    required this.onPinChanged,
    required this.onComplete,
    this.maxLength = 6,
    this.title,
  }) : super(key: key);

  @override
  State<PinKeypad> createState() => _PinKeypadState();
}

class _PinKeypadState extends State<PinKeypad> {
  late String _pin;

  @override
  void initState() {
    super.initState();
    _pin = '';
  }

  /// Add digit to PIN
  void _addDigit(String digit) {
    if (_pin.length < widget.maxLength) {
      setState(() {
        _pin += digit;
        widget.onPinChanged(_pin);

        // Auto-complete when max length reached
        if (_pin.length == widget.maxLength) {
          Future.delayed(const Duration(milliseconds: 100), () {
            widget.onComplete(_pin);
          });
        }
      });
    }
  }

  /// Remove last digit
  void _removeDigit() {
    if (_pin.isNotEmpty) {
      setState(() {
        _pin = _pin.substring(0, _pin.length - 1);
        widget.onPinChanged(_pin);
      });
    }
  }

  /// Clear all digits
  void _clear() {
    setState(() {
      _pin = '';
      widget.onPinChanged(_pin);
    });
  }

  /// Build PIN display (masked)
  Widget _buildPinDisplay() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.title != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8.0),
              child: Text(
                widget.title!,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textSecondary,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          const SizedBox(height: 16),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                widget.maxLength,
                (index) => Container(
                  margin: const EdgeInsets.symmetric(horizontal: 6),
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: index < _pin.length
                          ? AppColors.primary
                          : AppColors.gray300,
                      width: 2,
                    ),
                  ),
                  child: index < _pin.length
                      ? Center(
                          child: Container(
                            width: 10,
                            height: 10,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: AppColors.primary,
                            ),
                          ),
                        )
                      : null,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Build keypad button
  Widget _buildButton(String label, VoidCallback onPressed, {bool isDelete = false}) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.all(2),
        child: ElevatedButton(
          onPressed: onPressed,
          style: ElevatedButton.styleFrom(
            backgroundColor: isDelete ? AppColors.error : AppColors.gray100,
            foregroundColor: isDelete ? AppColors.white : AppColors.textPrimary,
            padding: const EdgeInsets.symmetric(vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: isDelete ? AppColors.white : AppColors.textPrimary,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildPinDisplay(),
        const SizedBox(height: 24),
        // Row 1: 1 2 3
        Row(
          children: [
            _buildButton('1', () => _addDigit('1')),
            _buildButton('2', () => _addDigit('2')),
            _buildButton('3', () => _addDigit('3')),
          ],
        ),
        const SizedBox(height: 4),
        // Row 2: 4 5 6
        Row(
          children: [
            _buildButton('4', () => _addDigit('4')),
            _buildButton('5', () => _addDigit('5')),
            _buildButton('6', () => _addDigit('6')),
          ],
        ),
        const SizedBox(height: 4),
        // Row 3: 7 8 9
        Row(
          children: [
            _buildButton('7', () => _addDigit('7')),
            _buildButton('8', () => _addDigit('8')),
            _buildButton('9', () => _addDigit('9')),
          ],
        ),
        const SizedBox(height: 4),
        // Row 4: Clear 0 Delete
        Row(
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(2),
                child: OutlinedButton(
                  onPressed: _clear,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.warning,
                    side: const BorderSide(
                      color: AppColors.warning,
                      width: 1.5,
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: const Text(
                    'Clear',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
            _buildButton('0', () => _addDigit('0')),
            _buildButton(
              '⌫',
              _removeDigit,
              isDelete: true,
            ),
          ],
        ),
      ],
    );
  }
}
