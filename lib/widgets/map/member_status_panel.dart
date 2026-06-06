import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/group_provider.dart';
import '../../theme/app_theme.dart';

class MemberStatusPanel extends StatelessWidget {
  final bool amIDetoured;
  final List<Widget> memberListCards;

  const MemberStatusPanel({
    super.key,
    required this.amIDetoured,
    required this.memberListCards,
  });

  @override
  Widget build(BuildContext context) {
    final gp = Provider.of<GroupProvider>(context);
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(
        top: Radius.circular(30),
      ),
      child: Container(
        constraints: const BoxConstraints(maxHeight: 330),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.bg0.withValues(alpha: 0.95), // Solid dark color to prevent lag
          border: Border(
            top: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
          ),
        ),
        child: Column(
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.white30,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 16),
            if (amIDetoured) ...[
              SizedBox(
                width: double.infinity,
                height: 45,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.orangeAccent,
                    foregroundColor: Colors.black,
                  ),
                  icon: const Icon(Icons.alt_route),
                  label: const Text(
                    'REJOIN ROUTE',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  onPressed: () => gp.rejoinRoute(),
                ),
              ),
              const SizedBox(height: 8),
            ],
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: gp.myStatus == 'active'
                      ? Colors.redAccent
                      : Colors.greenAccent,
                  foregroundColor: Colors.black,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                icon: Icon(
                  gp.myStatus == 'active'
                      ? Icons.stop_circle
                      : Icons.play_arrow,
                ),
                label: Text(
                  gp.myStatus == 'active'
                      ? 'I STOPPED'
                      : 'RESUME RIDING',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                onPressed: () => gp.toggleStatus(),
              ),
            ),
            const SizedBox(height: 12),
            const Divider(color: Colors.white24),
            Expanded(
              child: memberListCards.isEmpty
                  ? const Center(
                      child: Text(
                        'Waiting for others to join...',
                        style: TextStyle(color: Colors.white54),
                      ),
                    )
                  : ListView(
                      padding: EdgeInsets.zero,
                      children: memberListCards,
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
