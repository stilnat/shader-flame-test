import 'dart:ui';
import 'dart:ui' as ui;
import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'package:flame/palette.dart';
import 'package:flame/post_process.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

void main() {
  const bool useShader = true;
  const bool useFlame = true;
  if (useFlame) {
    runApp(GameWidget(game: RouterGame(useShader: useShader)));
  }
  else{
    runApp(const ShaderImageApp(useShader: useShader,));
  }
  
}

class CurvedScreenPostProcess extends PostProcess {
  CurvedScreenPostProcess();

  late final FragmentProgram _fragmentProgram;
  late final FragmentShader _fragmentShader;
  late final myPaint = Paint()..shader = _fragmentShader;

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    _fragmentProgram = await FragmentProgram.fromAsset(
      'shaders/curved_screen.frag',
    );
    _fragmentShader = _fragmentProgram.fragmentShader();
  }

  @override
  void postProcess(Vector2 size, Canvas canvas) {
    final subtree = rasterizeSubtree();


    _fragmentShader.setFloat(0, size.x); // uResolution.x
    _fragmentShader.setFloat(1, size.y); // uResolution.y
    _fragmentShader.setImageSampler(0, subtree);

    final paint = Paint()..shader = _fragmentShader;

    canvas.save();

    canvas.drawRect(Offset.zero & size.toSize(), paint);
    canvas.restore();
  }
}

class RouterGame extends FlameGame {
  bool useShader;

  RouterGame({required this.useShader});

  @override
  Future<void> onLoad() async {
    await super.onLoad();

    // Add a background
    world.add(
      RectangleComponent(
        size: Vector2(2000, 2000),
        paint: BasicPalette.brown.paint(),
        anchor: Anchor.center,
        position: Vector2.zero(),
      ),
    );

    // Load image
    final image = await images.load("screen.png");
    final imageRatio = image.height / image.width;

    // Create sprite component
    final screen = SpriteComponent.fromImage(image)
      ..anchor = Anchor.topLeft
      ..size = Vector2(200, 200 * imageRatio);

    if(useShader){
      world.add(
        PostProcessComponent(
          postProcess: CurvedScreenPostProcess(),
          children: [screen],
          size: screen.size,
        )..anchor = Anchor.center,
      );
    }
    else{
      world.add(screen);
    }
  }
}

class ShaderImageApp extends StatefulWidget {
  final bool useShader;

  const ShaderImageApp({super.key, required this.useShader});

  @override
  State<ShaderImageApp> createState() => _ShaderImageAppState();
}

class _ShaderImageAppState extends State<ShaderImageApp> {
  ui.FragmentShader? _shader;
  ui.Image? _image;

  final double scale = 0.2; // display scale

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final data = await rootBundle.load('assets/images/screen.png');
    final image = await decodeImageFromList(data.buffer.asUint8List());

    ui.FragmentShader? shader;
    if (widget.useShader) {
      final program = await ui.FragmentProgram.fromAsset('shaders/curved_screen.frag');
      shader = program.fragmentShader();
    }

    setState(() {
      _shader = shader;
      _image = image;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        backgroundColor: Colors.brown,
        body: _image == null
            ? const Center(child: CircularProgressIndicator())
            : Center(
                child: widget.useShader && _shader != null
                    // If shader enabled
                    ? CustomPaint(
                        painter: CRTPainter(_shader!, _image!),
                        size: Size(
                          _image!.width.toDouble() * scale,
                          _image!.height.toDouble() * scale,
                        ),
                      )
                    // Otherwise, draw the image normally
                    : Image.asset(
                        'assets/images/screen.png',
                        width: _image!.width.toDouble() * scale,
                        height: _image!.height.toDouble() * scale,
                        fit: BoxFit.contain,
                      ),
              ),
      ),
    );
  }
}

class CRTPainter extends CustomPainter {
  final ui.FragmentShader shader;
  final ui.Image image;

  CRTPainter(this.shader, this.image);

  @override
  void paint(Canvas canvas, Size size) {


    // Bind shader uniforms
    shader.setFloat(0, size.width);
    shader.setFloat(1, size.height);
    shader.setImageSampler(0, image);

    final paint = Paint()..shader = shader;
    final rect = Offset.zero & Size(size.width, size.height);
    canvas.drawRect(rect, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

