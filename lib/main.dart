import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
// --- 追加：通知用のパッケージ ---
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

// 通知プラグインをグローバルまたはクラス内で管理できるようにします
final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
FlutterLocalNotificationsPlugin();

void main() async {
  // --- 追加：初期化処理 ---
  WidgetsFlutterBinding.ensureInitialized();

  const DarwinInitializationSettings initializationSettingsDarwin =
  DarwinInitializationSettings(
    requestAlertPermission: true,
    requestBadgePermission: true,
    requestSoundPermission: true,
  );
  const InitializationSettings initializationSettings =
  InitializationSettings(iOS: initializationSettingsDarwin);

  await flutterLocalNotificationsPlugin.initialize(initializationSettings);
  tz.initializeTimeZones();

  runApp(const TodoApp());
}

class TodoApp extends StatelessWidget {
  const TodoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const CupertinoApp(
      title: 'Cupertino ToDo',
      theme: CupertinoThemeData(primaryColor: CupertinoColors.systemBlue),
      home: TodoListPage(),
    );
  }
}

class TodoItem {
  String title;
  bool isDone;
  TodoItem({required this.title, this.isDone = false});
}

class TodoListPage extends StatefulWidget {
  const TodoListPage({super.key});
  @override
  State<TodoListPage> createState() => _TodoListPageState();
}

class _TodoListPageState extends State<TodoListPage> {
  final List<TodoItem> _todoList = [];
  final TextEditingController _textController = TextEditingController();

  // --- 追加：5秒後に通知を飛ばすメソッド ---
  Future<void> _scheduleNotification(String title) async {
    await flutterLocalNotificationsPlugin.zonedSchedule(
      0,
      'タスクのリマインダー',
      '「$title」の時間です！',
      tz.TZDateTime.now(tz.local).add(const Duration(seconds: 5)), // テスト用に5秒後
      const NotificationDetails(
        iOS: DarwinNotificationDetails(presentAlert: true, presentSound: true),
      ),
// 名前が「UILocalNotificationDateInterpretation」から「...Interpretation」へ微修正されました
      uiLocalNotificationDateInterpretation:
      UILocalNotificationDateInterpretation.absoluteTime,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
    );
  }

  void _addTodoItem(String title) {
    if (title.isNotEmpty) {
      setState(() {
        _todoList.add(TodoItem(title: title));
      });
      // --- 追加：タスク追加時に5秒後の通知を予約してみる ---
      _scheduleNotification(title);
      _textController.clear();
    }
  }

  // --- (中略：他のメソッドは今のままでOK) ---
  void _toggleTodoItem(int index) { setState(() { _todoList[index].isDone = !_todoList[index].isDone; }); }
  void _removeTodoItem(int index) { setState(() { _todoList.removeAt(index); }); }

  void _showAddDialog() {
    showCupertinoDialog(
      context: context,
      builder: (BuildContext context) {
        return CupertinoAlertDialog(
          title: const Text('新規タスク'),
          content: Padding(
            padding: const EdgeInsets.only(top: 10.0),
            child: CupertinoTextField(
              controller: _textController,
              placeholder: 'タスクを入力してください',
              autofocus: true,
            ),
          ),
          actions: [
            CupertinoDialogAction(
              isDestructiveAction: true,
              onPressed: () { _textController.clear(); Navigator.pop(context); },
              child: const Text('キャンセル'),
            ),
            CupertinoDialogAction(
              isDefaultAction: true,
              onPressed: () { _addTodoItem(_textController.text); Navigator.pop(context); },
              child: const Text('追加'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        middle: const Text('ToDoリスト'),
        trailing: CupertinoButton(
          padding: EdgeInsets.zero,
          onPressed: _showAddDialog,
          child: const Icon(CupertinoIcons.add),
        ),
      ),
      child: SafeArea(
        child: _todoList.isEmpty
            ? const Center(child: Text('タスクがありません。'))
            : ListView.builder(
          itemCount: _todoList.length,
          itemBuilder: (context, index) {
            final item = _todoList[index];
            return Dismissible(
              key: Key(item.title + index.toString()),
              onDismissed: (direction) => _removeTodoItem(index),
              child: GestureDetector(
                onTap: () => _toggleTodoItem(index),
                child: Container(
                  padding: const EdgeInsets.all(16.0),
                  child: Row(
                    children: [
                      Icon(item.isDone ? CupertinoIcons.check_mark_circled_solid : CupertinoIcons.circle),
                      const SizedBox(width: 16),
                      Text(item.title),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}