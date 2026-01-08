// Flutterのマテリアルデザインライブラリをインポート
import 'package:flutter/material.dart';
// キーボードイベント処理用のサービスをインポート
import 'package:flutter/services.dart';

// アプリのエントリーポイント
void main() {
  // MyAppウィジェットを起動
  runApp(const MyApp());
}

// アプリ全体の設定を行うウィジェット（状態を持たない）
class MyApp extends StatelessWidget {
  // コンストラクタ
  const MyApp({super.key});

  // UIを構築するメソッド
  @override
  Widget build(BuildContext context) {
    // マテリアルデザインのアプリとして設定
    return MaterialApp(
      // アプリのタイトル
      title: 'Flutter Paint',
      // テーマ設定
      theme: ThemeData(
        // 青色をベースにしたカラースキーム
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        // Material3デザインを有効化
        useMaterial3: true,
      ),
      // ホーム画面としてHomePageを表示
      home: const HomePage(),
    );
  }
}

// ホーム画面ウィジェット（状態を持つ）
class HomePage extends StatefulWidget {
  // コンストラクタ
  const HomePage({super.key});

  // 状態オブジェクトを作成
  @override
  State<HomePage> createState() => _HomePageState();
}

// HomePageの状態を管理するクラス
class _HomePageState extends State<HomePage> {
  // 描画したストローク（線）のリスト
  final List<List<Offset>> _strokes = [];
  // Undoで消したストロークを保存するリスト（Redo用）
  final List<List<Offset>> _redoStrokes = [];
  // 現在描画中のストローク
  List<Offset> _currentStroke = [];

  // Undo処理：最後のストロークを取り消す
  void _undo() {
    // ストロークがあれば
    if (_strokes.isNotEmpty) {
      // 状態を更新
      setState(() {
        // 最後のストロークをRedoリストに移動
        _redoStrokes.add(_strokes.removeLast());
      });
    }
  }

  // Redo処理：取り消したストロークを復元
  void _redo() {
    // Redoリストにストロークがあれば
    if (_redoStrokes.isNotEmpty) {
      // 状態を更新
      setState(() {
        // Redoリストから取り出してストロークリストに戻す
        _strokes.add(_redoStrokes.removeLast());
      });
    }
  }

  // UIを構築するメソッド
  @override
  Widget build(BuildContext context) {
    // 基本的な画面構造
    // キーボードショートカットを処理するウィジェットで包む
    return CallbackShortcuts(
      // ショートカットとコールバックのマッピング
      bindings: {
        // Cmd+Z (Mac) / Ctrl+Z (Windows/Linux) でUndo
        const SingleActivator(LogicalKeyboardKey.keyZ, meta: true): _undo,
        // Cmd+Shift+Z (Mac) でRedo
        const SingleActivator(LogicalKeyboardKey.keyZ, meta: true, shift: true): _redo,
        // Ctrl+Z (Windows/Linux) でUndo
        const SingleActivator(LogicalKeyboardKey.keyZ, control: true): _undo,
        // Ctrl+Shift+Z (Windows/Linux) でRedo
        const SingleActivator(LogicalKeyboardKey.keyZ, control: true, shift: true): _redo,
      },
      // フォーカスを受け取るためのウィジェット
      child: Focus(
        // 自動的にフォーカスを取得
        autofocus: true,
        child: Scaffold(
          // 上部のアプリバー
          appBar: AppBar(
            // アプリバーの背景色
            backgroundColor: Theme.of(context).colorScheme.inversePrimary,
            // アプリバーのタイトル
            title: const Text('Flutter Paint'),
            // アプリバー右側のアクションボタン
            actions: [
              // Undoボタン
              IconButton(
                // 戻るアイコン
                icon: const Icon(Icons.undo),
                // ストロークがなければ無効化
                onPressed: _strokes.isNotEmpty ? _undo : null,
              ),
              // Redoボタン
              IconButton(
                // やり直しアイコン
                icon: const Icon(Icons.redo),
                // Redoリストが空なら無効化
                onPressed: _redoStrokes.isNotEmpty ? _redo : null,
              ),
            ],
          ),
          // 画面本体：ジェスチャー検出で包む
          body: GestureDetector(
            // ドラッグ開始時に呼ばれるコールバック
            onPanStart: (details) {
              // 状態を更新
              setState(() {
                // 新しいストロークを開始
                _currentStroke = [details.localPosition];
                // 新しい描画を始めたらRedoリストをクリア
                _redoStrokes.clear();
              });
            },
            // ドラッグ中に呼ばれるコールバック
            onPanUpdate: (details) {
              // 状態を更新して再描画
              setState(() {
                // 現在のストロークに座標を追加
                _currentStroke.add(details.localPosition);
              });
            },
            // ドラッグ終了時に呼ばれるコールバック
            onPanEnd: (details) {
              // 状態を更新
              setState(() {
                // 現在のストロークをリストに追加
                _strokes.add(_currentStroke);
                // 現在のストロークをリセット
                _currentStroke = [];
              });
            },
            // カスタム描画ウィジェット
            child: CustomPaint(
              // 描画ロジックを担当するペインター
              painter: DrawingPainter(_strokes, _currentStroke),
              // 画面いっぱいに広げる
              size: Size.infinite,
            ),
          ),
        ),
      ),
    );
  }
}

// 実際の描画処理を行うクラス
class DrawingPainter extends CustomPainter {
  // 確定したストロークのリスト
  final List<List<Offset>> strokes;
  // 現在描画中のストローク
  final List<Offset> currentStroke;

  // コンストラクタ
  DrawingPainter(this.strokes, this.currentStroke);

  // 描画処理
  @override
  void paint(Canvas canvas, Size size) {
    // ペイント（筆）の設定
    final paint = Paint()
      // 線の色を黒に設定
      ..color = Colors.black
      // 線の太さを1ピクセルに設定
      ..strokeWidth = 1.0
      // 線の端を丸くする
      ..strokeCap = StrokeCap.round;

    // 確定した全てのストロークを描画
    for (final stroke in strokes) {
      // ストローク内の点をループ
      for (int i = 0; i < stroke.length - 1; i++) {
        // 2点間に線を描画
        canvas.drawLine(stroke[i], stroke[i + 1], paint);
      }
    }

    // 現在描画中のストロークを描画
    for (int i = 0; i < currentStroke.length - 1; i++) {
      // 2点間に線を描画
      canvas.drawLine(currentStroke[i], currentStroke[i + 1], paint);
    }
  }

  // 再描画が必要かどうかを判定（常にtrue）
  @override
  bool shouldRepaint(DrawingPainter oldDelegate) => true;
}
