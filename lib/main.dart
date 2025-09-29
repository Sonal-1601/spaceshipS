import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:audioplayers/audioplayers.dart';
import 'dart:math';
import 'dart:async';

void main() {
  runApp(const SpaceGameApp());
}

class SpaceGameApp extends StatelessWidget {
  const SpaceGameApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Space Shooter',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
      ),
      home: const SpaceGame(),
      debugShowCheckedModeBanner: false,
    );
  }
}

class SpaceGame extends StatefulWidget {
  const SpaceGame({super.key});

  @override
  State<SpaceGame> createState() => _SpaceGameState();
}

class _SpaceGameState extends State<SpaceGame> with TickerProviderStateMixin {
  late AnimationController _backgroundController;
  late AnimationController _planetController;
  late Animation<double> _backgroundAnimation;
  late Animation<double> _planetAnimation;
  
  // Game objects
  double spaceshipX = 0;
  double spaceshipY = 0;
  List<Bullet> bullets = [];
  List<Alien> aliens = [];
  List<Planet> planets = [];
  int score = 0;
  bool gameStarted = false;
  int level = 1;
  
  // Game loop
  Timer? gameTimer;
  AudioPlayer audioPlayer = AudioPlayer();
  AudioPlayer backgroundMusicPlayer = AudioPlayer();
  bool soundEnabled = true;

  @override
  void initState() {
    super.initState();
    _backgroundController = AnimationController(
      duration: const Duration(seconds: 20),
      vsync: this,
    )..repeat();
    
    _planetController = AnimationController(
      duration: const Duration(seconds: 30),
      vsync: this,
    )..repeat();
    
    _backgroundAnimation = Tween<double>(
      begin: 0,
      end: 1,
    ).animate(_backgroundController);
    
    _planetAnimation = Tween<double>(
      begin: 0,
      end: 1,
    ).animate(_planetController);
    
    _initializePlanets();
    _startBackgroundMusic();
    _startGame();
  }
  
  void _initializePlanets() {
    final random = Random(123);
    for (int i = 0; i < 3; i++) {
      planets.add(Planet(
        x: random.nextDouble() * 200,
        y: random.nextDouble() * 400,
        size: 60 + random.nextDouble() * 40,
      ));
    }
  }
  
  void _startBackgroundMusic() async {
    if (soundEnabled) {
      try {
        // Since we don't have actual audio files, we'll use system sounds
        // In a real app, you would use: await backgroundMusicPlayer.play(AssetSource('sounds/background_music.mp3'));
        await backgroundMusicPlayer.setVolume(0.3);
        await backgroundMusicPlayer.setReleaseMode(ReleaseMode.loop);
      } catch (e) {
        print('Error starting background music: $e');
      }
    }
  }
  
  void _playShootSound() async {
    if (soundEnabled) {
      try {
        // Play a system sound for shooting
        await audioPlayer.play(AssetSource('sounds/shoot.wav'));
      } catch (e) {
        // Fallback to system sound if file not found
        print('Shoot sound: Pew! Pew!');
      }
    }
  }
  
  void _playExplosionSound() async {
    if (soundEnabled) {
      try {
        // Play a system sound for explosion
        await audioPlayer.play(AssetSource('sounds/explosion.wav'));
      } catch (e) {
        // Fallback to system sound if file not found
        print('Explosion sound: Boom!');
      }
    }
  }
  
  void _startGame() {
    setState(() {
      gameStarted = true;
      score = 0;
      level = 1;
      bullets.clear();
      aliens.clear();
    });
    
    // Spawn aliens periodically with increasing difficulty
    Timer.periodic(const Duration(seconds: 2), (timer) {
      if (mounted) {
        setState(() {
          aliens.add(Alien(
            x: Random().nextDouble() * 300,
            y: -50,
            speed: 1 + Random().nextDouble() * (1 + level * 0.5),
            type: Random().nextInt(3), // 3 different alien types
          ));
        });
      }
    });
    
    // Game loop
    gameTimer = Timer.periodic(const Duration(milliseconds: 16), (timer) {
      _updateGame();
    });
  }
  
  void _updateGame() {
    if (!mounted) return;
    
    setState(() {
      // Level up every 100 points
      level = (score ~/ 100) + 1;
      
      // Move bullets
      bullets.removeWhere((bullet) {
        bullet.y -= 5;
        return bullet.y < -50;
      });
      
      // Move aliens
      aliens.removeWhere((alien) {
        alien.y += alien.speed;
        return alien.y > 600;
      });
      
      // Check collisions
      bullets.removeWhere((bullet) {
        aliens.removeWhere((alien) {
          if ((bullet.x - alien.x).abs() < 30 && (bullet.y - alien.y).abs() < 30) {
            score += 10 * (alien.type + 1); // Different points for different alien types
            _playExplosionSound(); // Play explosion sound
            return true;
          }
          return false;
        });
        return false;
      });
    });
  }
  
  void _shoot() {
    setState(() {
      bullets.add(Bullet(
        x: spaceshipX + 25,
        y: spaceshipY,
      ));
    });
    _playShootSound(); // Play shoot sound
  }
  
  @override
  void dispose() {
    _backgroundController.dispose();
    _planetController.dispose();
    gameTimer?.cancel();
    audioPlayer.dispose();
    backgroundMusicPlayer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: GestureDetector(
        onPanUpdate: (details) {
          setState(() {
            spaceshipX = (details.localPosition.dx - 25).clamp(0, 300);
            spaceshipY = (details.localPosition.dy - 25).clamp(0, 500);
          });
        },
        onTap: _shoot,
        child: Container(
          width: double.infinity,
          height: double.infinity,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0xFF000428),
                Color(0xFF004e92),
                Color(0xFF000428),
              ],
            ),
          ),
          child: Stack(
            children: [
              // Multi-layered animated background
              AnimatedBuilder(
                animation: _backgroundAnimation,
                builder: (context, child) {
                  return CustomPaint(
                    painter: StarFieldPainter(_backgroundAnimation.value),
                    size: Size.infinite,
                  );
                },
              ),
              
              // Animated planets
              AnimatedBuilder(
                animation: _planetAnimation,
                builder: (context, child) {
                  return CustomPaint(
                    painter: PlanetFieldPainter(_planetAnimation.value, planets),
                    size: Size.infinite,
                  );
                },
              ),
              
              // Spaceship with vector graphics
              Positioned(
                left: spaceshipX,
                top: spaceshipY,
                child: Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(25),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.cyan.withOpacity(0.8),
                        blurRadius: 15,
                        spreadRadius: 3,
                      ),
                    ],
                  ),
                  child: SvgPicture.asset(
                    'assets/images/spaceship.svg',
                    width: 50,
                    height: 50,
                  ),
                ),
              ),
              
              // Bullets
              ...bullets.map((bullet) => Positioned(
                left: bullet.x,
                top: bullet.y,
                child: Container(
                  width: 4,
                  height: 10,
                  decoration: BoxDecoration(
                    color: Colors.yellow,
                    borderRadius: BorderRadius.circular(2),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.yellow.withOpacity(0.8),
                        blurRadius: 5,
                      ),
                    ],
                  ),
                ),
              )),
              
              // Aliens with different types
              ...aliens.map((alien) => Positioned(
                left: alien.x,
                top: alien.y,
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: _getAlienColor(alien.type).withOpacity(0.6),
                        blurRadius: 10,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: SvgPicture.asset(
                    'assets/images/alien.svg',
                    width: 40,
                    height: 40,
                    colorFilter: ColorFilter.mode(
                      _getAlienColor(alien.type),
                      BlendMode.srcIn,
                    ),
                  ),
                ),
              )),
              
              // Score and Level
              Positioned(
                top: 50,
                left: 20,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Score: $score',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      'Level: $level',
                      style: const TextStyle(
                        color: Colors.cyan,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              
              // Sound toggle button
              Positioned(
                top: 50,
                right: 20,
                child: GestureDetector(
                  onTap: () {
                    setState(() {
                      soundEnabled = !soundEnabled;
                    });
                    if (soundEnabled) {
                      _startBackgroundMusic();
                    } else {
                      backgroundMusicPlayer.stop();
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.5),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Icon(
                      soundEnabled ? Icons.volume_up : Icons.volume_off,
                      color: Colors.white,
                      size: 24,
                    ),
                  ),
                ),
              ),
              
              // Instructions
              if (!gameStarted)
                const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'SPACE SHOOTER',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 32,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 20),
            Text(
                        'Drag to move spaceship\nTap to shoot',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 18,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
  
  Color _getAlienColor(int type) {
    switch (type) {
      case 0:
        return Colors.red;
      case 1:
        return Colors.purple;
      case 2:
        return Colors.orange;
      default:
        return Colors.red;
    }
  }
}

class Bullet {
  double x;
  double y;
  
  Bullet({required this.x, required this.y});
}

class Alien {
  double x;
  double y;
  double speed;
  int type;
  
  Alien({required this.x, required this.y, required this.speed, required this.type});
}

class Planet {
  double x;
  double y;
  double size;
  
  Planet({required this.x, required this.y, required this.size});
}

class StarFieldPainter extends CustomPainter {
  final double animationValue;
  
  StarFieldPainter(this.animationValue);
  
  @override
  void paint(Canvas canvas, Size size) {
    final random = Random(42); // Fixed seed for consistent stars
    
    // Draw multiple layers of stars with different speeds
    for (int layer = 0; layer < 3; layer++) {
      final paint = Paint()
        ..color = Colors.white.withOpacity(0.8 - layer * 0.2)
        ..style = PaintingStyle.fill;
      
      final speed = 1 + layer * 0.5;
      final starCount = 50 + layer * 25;
      
      for (int i = 0; i < starCount; i++) {
        final x = random.nextDouble() * size.width;
        final y = (random.nextDouble() * size.height + animationValue * size.height * speed) % size.height;
        final radius = random.nextDouble() * (2 - layer * 0.5) + 0.5;
        
        canvas.drawCircle(Offset(x, y), radius, paint);
      }
    }
  }
  
  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

class PlanetFieldPainter extends CustomPainter {
  final double animationValue;
  final List<Planet> planets;
  
  PlanetFieldPainter(this.animationValue, this.planets);
  
  @override
  void paint(Canvas canvas, Size size) {
    for (final planet in planets) {
      final paint = Paint()
        ..color = Colors.orange.withOpacity(0.3)
        ..style = PaintingStyle.fill;
      
      final x = planet.x + animationValue * 50;
      final y = (planet.y + animationValue * size.height * 0.1) % size.height;
      
      canvas.drawCircle(
        Offset(x, y),
        planet.size * 0.5,
        paint,
      );
      
      // Add glow effect
      final glowPaint = Paint()
        ..color = Colors.orange.withOpacity(0.1)
        ..style = PaintingStyle.fill;
      
      canvas.drawCircle(
        Offset(x, y),
        planet.size * 0.8,
        glowPaint,
      );
    }
  }
  
  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
