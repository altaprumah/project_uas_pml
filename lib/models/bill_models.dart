// OWNER: Lilis
class ExpenseItem {
  final String id;
  final String title;
  final String paidBy;
  final int amount;

  const ExpenseItem({
    required this.id,
    required this.title,
    required this.paidBy,
    required this.amount,
  });
}

String formatRupiah(int amount) {
  final isNegative = amount < 0;
  final digits = amount.abs().toString();
  final buffer = StringBuffer();

  for (var i = 0; i < digits.length; i++) {
    final positionFromEnd = digits.length - i;
    buffer.write(digits[i]);
    if (positionFromEnd > 1 && positionFromEnd % 3 == 1) {
      buffer.write('.');
    }
  }

  return '${isNegative ? '-' : ''}Rp $buffer';
}
