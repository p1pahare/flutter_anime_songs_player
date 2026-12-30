import 'package:anime_themes_player/controllers/dashboard_controller.dart';
import 'package:anime_themes_player/utilities/values.dart';
import 'package:anime_themes_player/views/online_video_player.dart';
import 'package:anime_themes_player/widgets/better_icon_button.dart';
import 'package:anime_themes_player/widgets/lyrics_panel.dart';
import 'package:anime_themes_player/widgets/player_buttons.dart';
import 'package:animated_reorderable/animated_reorderable.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import 'package:get/get.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:random_gradient_image/random_gradient_image.dart';

class CurrentPlaying extends StatefulWidget {
  const CurrentPlaying({Key? key}) : super(key: key);
  static const routeName = '/CurrentlyPlaying';

  @override
  State<CurrentPlaying> createState() => _CurrentPlayingState();
}

class _CurrentPlayingState extends State<CurrentPlaying> {
  double audioHeight = 0;
  bool showVideo = false;
  bool showSearchBar = false;
  MediaItem? lyricsItem;
  final GlobalKey<AnimatedReorderableState> _listKey = GlobalKey();

  @override
  void didChangeDependencies() {
    audioHeight = context.height * (showVideo ? 0.42 : 0.28)
;
    super.didChangeDependencies();
  }

  @override
  void initState() {
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    final DashboardController _controller = Get.find();
    return Scaffold(
      appBar: PreferredSize(
          child: AppBar(
            leading: IconButton(
              icon: Icon(
                Icons.arrow_back_ios,
                color: Theme.of(context).iconTheme.color,
              ),
              onPressed: () => Navigator.of(context).pop(),
            ),
            centerTitle: true,
            title: const Text(Values.currentlyPlaying),
            actions: [
              PopupMenuButton<int>(
                onSelected: (optionNumber) =>
                    _onSelected(_controller, optionNumber),
                itemBuilder: (BuildContext context) {
                  return [
                    1,
                    if (_controller.trackName.text.isEmpty && !showSearchBar) 2,
                    if (!showVideo) 3,
                    4
                  ].map((int choice) {
                    return PopupMenuItem<int>(
                      value: choice,
                      child: _optionButtons(_controller, choice),
                    );
                  }).toList();
                },
              ),
            ],
          ),
          preferredSize: const Size.fromHeight(40)),
      bottomNavigationBar: lyricsItem == null
          ? null
          : LyricsPanel(
              key: ValueKey(lyricsItem!.id),
              animeName: lyricsItem!.album ?? '',
              themeName: lyricsItem!.title,
              onClose: () => setState(() => lyricsItem = null),
            ),
      body: GetBuilder<DashboardController>(
        init: DashboardController(),
        initState: (_) {},
        builder: (_) {
          if (!_.playerLoaded) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(18.0),
                child: Text(
                  Values.noThemesBeingPlayed,
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (showSearchBar)
                SearchBar(
                  dashboardController: _,
                  toggleOffSearchBar: () => setState(() {
                    showSearchBar = false;
                  }),
                ),
              if (!showVideo)
                AnimatedContainer(
                    height: audioHeight,
                    duration: const Duration(seconds: 2),
                    curve: Curves.fastOutSlowIn,
                    child: Stack(
                      alignment: Alignment.bottomRight,
                      children: [
                        MediaInfo(audioPlayer: _.underPlayer!),
                        Container(
                          alignment: Alignment.bottomRight,
                          width: context.width * 0.64,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              SeekBar(audioPlayer: _.underPlayer!),
                              PlayerButtons(
                                _.underPlayer!,
                              ),
                            ],
                          ),
                        ),
                      ],
                    )),
              if (showVideo)
                AnimatedContainer(
                  height: audioHeight,
                  duration: const Duration(seconds: 2),
                  curve: Curves.fastOutSlowIn,
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      mainAxisSize: MainAxisSize.max,
                      children: [
                        OnlineVideoPlayer(
                          key: Get.find<GlobalKey<OnlineVideoPlayerState>>(),
                        ),
                        MediaInfo(audioPlayer: _.underPlayer!, noThumb: true),
                        PlayerButtons(
                          _.underPlayer!,
                          videoMode: true,
                        ),
                      ],
                    ),
                  ),
                ),
              Expanded(
                child: Builder(builder: (context) {
                  final items = _.mediaItems;
                  // Reordering a filtered (search) view would not map to the
                  // real queue positions, so dragging is only allowed unfiltered.
                  final canReorder = _.trackName.text.isEmpty;
                  Widget buildItem(MediaItem item, int index) =>
                      MediaInfoFromMediaItem(
                          key: ValueKey(item.id),
                          mediaItem: item,
                          index: index,
                          showVideo: showVideo,
                          dashboardController: _);
                  return AnimatedReorderable.list(
                    key: _listKey,
                    keyGetter: (index) => ValueKey(items[index].id),
                    reorder: ReorderOptions(
                      draggableGetter: (index) => canReorder,
                      onReorder: (moves) {
                        // Keep the local list in sync, then apply the same
                        // order to the real player queue.
                        moves.apply(items);
                        _.reorderPlayerItems(
                            items.map((item) => item.id).toList());
                      },
                    ),
                    swipeToRemove: SwipeToRemoveOptions(
                      onSwipeToRemove: (index) {
                        final item = items.removeAt(index);
                        _.removeThemeFromPlayerById(item.id);
                        _listKey.currentState?.removeItem(
                          index,
                          (context, animation) => FadeTransition(
                            opacity: animation,
                            child: buildItem(item, index),
                          ),
                        );
                      },
                    ),
                    listView: ListView.builder(
                      itemCount: items.length,
                      itemBuilder: (context, index) =>
                          buildItem(items[index], index),
                    ),
                  );
                }),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _optionButtons(
      DashboardController dashboardController, int optionNumber) {
    switch (optionNumber) {
      case 1:
        return Row(
          children: [
            Container(
              alignment: Alignment.centerLeft,
              width: 35,
              child: Icon(
                Icons.cancel_sharp,
                color: Get.textTheme.bodyMedium!.color,
                size: 20,
              ),
            ),
            Text(
              Values.closePlayer,
              style: TextStyle(
                  color: Get.textTheme.bodyMedium!.color, fontSize: 12),
            )
          ],
        );
      case 2:
        return Row(
          children: [
            Container(
              alignment: Alignment.centerLeft,
              width: 35,
              child: Icon(
                !showVideo ? Icons.video_file_sharp : Icons.audio_file_sharp,
                color: Get.textTheme.bodyMedium!.color,
                size: 20,
              ),
            ),
            Text(
              !showVideo ? Values.switchToVideo : Values.switchToAudio,
              style: TextStyle(
                  color: Get.textTheme.bodyMedium!.color, fontSize: 12),
            ),
          ],
        );
      case 3:
        return Row(
          children: [
            Container(
              alignment: Alignment.centerLeft,
              width: 35,
              child: Icon(
                Icons.search_outlined,
                color: Get.textTheme.bodyMedium!.color,
                size: 20,
              ),
            ),
            Text(
              Values.search,
              style: TextStyle(
                  color: Get.textTheme.bodyMedium!.color, fontSize: 12),
            ),
          ],
        );
      case 4:
        return Row(
          children: [
            Container(
              alignment: Alignment.centerLeft,
              width: 35,
              child: Icon(
                Icons.lyrics_outlined,
                color: Get.textTheme.bodyMedium!.color,
                size: 20,
              ),
            ),
            Text(
              'Lyrics',
              style: TextStyle(
                  color: Get.textTheme.bodyMedium!.color, fontSize: 12),
            ),
          ],
        );
      default:
        return const SizedBox.shrink();
    }
  }

  void _showLyrics(DashboardController controller) {
    final index = controller.underPlayer?.currentIndex;
    final source = index == null ? null : controller.currentAudioSource(index);
    if (source == null) return;
    setState(() => lyricsItem = source.sequence.first.tag as MediaItem);
  }

  void _onSelected(
      DashboardController dashboardController, int optionNumber) async {
    switch (optionNumber) {
      case 1:
        {
          dashboardController.stopPlayer();
          Get.back();
        }
        break;
      case 2:
        {
          setState(() {
            showVideo = !showVideo;
            audioHeight = context.height * (showVideo ? 0.42 : 0.28);
          });
          if (showVideo) {
            await dashboardController.underPlayer?.pause();
          } else {
            await dashboardController.underPlayer?.play();
          }
        }
        break;
      case 3:
        {
          setState(() {
            showSearchBar = true;
          });
        }
        break;
      case 4:
        _showLyrics(dashboardController);
        break;
      default:
        {}
    }
  }
}

class MediaInfoFromMediaItem extends StatelessWidget {
  const MediaInfoFromMediaItem(
      {super.key,
      required this.mediaItem,
      required this.index,
      required this.showVideo,
      required this.dashboardController});
  final MediaItem mediaItem;
  final int index;
  final DashboardController dashboardController;
  final bool showVideo;

  @override
  Widget build(BuildContext context) {
    final artUrl = mediaItem.artUri?.toString();
    final player = dashboardController.underPlayer;

    return StreamBuilder<int?>(
      stream: player?.currentIndexStream,
      builder: (context, indexSnapshot) {
        final queueIndex = dashboardController.getIndexFromAlbumId(mediaItem.id);
        final isActive =
            (indexSnapshot.data ?? player?.currentIndex) == queueIndex;

        return StreamBuilder<PlayerState>(
          stream: player?.playerStateStream,
          builder: (context, playerSnapshot) {
            final isPlaying = isActive &&
                (playerSnapshot.data?.playing ?? player?.playing ?? false);

            return Container(
              margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: isActive
                    ? const Color(0xff1ED760).withOpacity( 0.10)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(10),
                border: isActive
                    ? Border.all(
                        color: const Color(0xff1ED760).withOpacity( 0.22),
                        width: 1,
                      )
                    : null,
              ),
              child: Material(
                key: ValueKey(mediaItem.id),
                type: MaterialType.transparency,
                borderRadius: BorderRadius.circular(10),
                child: ListTile(
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  onTap: () async {
                    await dashboardController.playFromPlayer(mediaItem.id);
                  },
                  leading: TrackArtwork(
                    seed: mediaItem.id,
                    imageUrl: artUrl,
                    width: 60,
                    height: 60,
                    borderRadius: 6,
                  ),
                  title: Text(
                    mediaItem.title,
                    style: TextStyle(
                      color: isActive ?  Get.theme.primaryColor : null,
                      fontWeight: isActive ? FontWeight.w600 : null,
                    ),
                  ),
                  subtitle: Text(mediaItem.album?.toString() ?? ''),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (isActive)
                        PlayingEqualizer(
                          isPlaying: isPlaying,
                          color:  Get.theme.primaryColor ,
                        ),
                      const SizedBox(width: 8),
                      BetterButton(
                        icon: isActive
                            ? (isPlaying
                                ? Icons.pause_circle_rounded
                                : Icons.play_circle_rounded)
                            : Icons.play_circle_rounded,
                        onPressed: () async {
                          if (isActive && isPlaying) {
                            await player?.pause();
                          } else {
                            await dashboardController.playFromPlayer(mediaItem.id);
                            await player?.play();
                            if (showVideo) {
                              Get.find<GlobalKey<OnlineVideoPlayerState>>()
                                  .currentState
                                  ?.setDataSource(index: queueIndex);
                            }
                          }
                        },
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class SeekBar extends StatelessWidget {
  const SeekBar({
    super.key,
    required AudioPlayer audioPlayer,
  }) : _audioPlayer = audioPlayer;

  final AudioPlayer _audioPlayer;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18.0, vertical: 10),
      child: StreamBuilder<Duration?>(
        stream: _audioPlayer.durationStream,
        builder: (_, fullDurationSnap) {
          final fullDuration = fullDurationSnap.data;

          if (fullDuration == null) {
            return const SizedBox(
              height: 0,
              width: 0,
            );
          } else {
            return StreamBuilder<Duration>(
                stream: _audioPlayer.positionStream,
                builder: (context, currentDurationSnap) {
                  final currentDuration = currentDurationSnap.data;
                  // log("${currentDuration?.inSeconds} ${fullDuration.inSeconds}");

                  if (currentDuration == null) {
                    return const SizedBox(
                      height: 0,
                      width: 0,
                    );
                  } else {
                    return Slider(
                        value:
                            currentDuration.inSeconds > fullDuration.inSeconds
                                ? fullDuration.inSeconds.toDouble()
                                : currentDuration.inSeconds.toDouble(),
                        max: fullDuration.inSeconds.toDouble(),
                        onChanged: (val) {
                          _audioPlayer.seek(Duration(seconds: val.toInt()));
                        });
                  }
                });
          }
        },
      ),
    );
  }
}

class MediaInfo extends StatelessWidget {
  const MediaInfo({super.key, required this.audioPlayer, this.noThumb = false});
  final AudioPlayer audioPlayer;
  final bool noThumb;
  @override
  Widget build(BuildContext context) {
    return StreamBuilder<int?>(
        stream: audioPlayer.currentIndexStream,
        builder: (context, indexShot) {
          if (!indexShot.hasData || indexShot.data == null) {
            return const SizedBox(
              width: 0,
            );
          } else {
            final AudioSource? _currentSource = Get.find<DashboardController>()
                .currentAudioSource(indexShot.data ?? -1);
            if (_currentSource == null) {
              return const SizedBox(
                width: 0,
              );
            }
            final mediaItem = _currentSource.sequence.first.tag as MediaItem;
            final artUrl = mediaItem.artUri?.toString();
            return Padding(
              padding: EdgeInsets.zero,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (!noThumb)
                    SizedBox(
                      width: (context.width * 0.36).clamp(120.0, 220.0),
                      height: context.height * 0.28,
                      child: TrackArtwork(
                        seed: mediaItem.id,
                        imageUrl: artUrl,
                        width: (context.width * 0.36).clamp(120.0, 220.0),
                        height: context.height * 0.28,
                        borderRadius: 6,
                      ),
                    ),
                  Expanded(
                      child: Padding(
                    padding: const EdgeInsets.only(bottom: 24.0),
                    child: ThemeTitleAlbumArtist(
                        title: mediaItem.title,
                        album: mediaItem.album,
                        artist: mediaItem.artist),
                  ))
                ],
              ),
            );
          }
        });
  }
}

class TrackArtwork extends StatelessWidget {
  const TrackArtwork({
    super.key,
    required this.seed,
    required this.imageUrl,
    required this.width,
    required this.height,
    required this.borderRadius,
  });

  final String seed;
  final String? imageUrl;
  final double width;
  final double height;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    final hasImage = imageUrl != null && imageUrl!.isNotEmpty;

    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(
          color: Theme.of(context).colorScheme.primary.withOpacity( 0.18),
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (hasImage)
              Image(
                image: CachedNetworkImageProvider(imageUrl!),
                fit: BoxFit.cover,
              )
            else
              RandomGradientImage(seed: seed),
          ],
        ),
      ),
    );
  }
}

class ThemeTitleAlbumArtist extends StatelessWidget {
  const ThemeTitleAlbumArtist(
      {super.key,
      required this.album,
      required this.artist,
      required this.title});
  final String? title;
  final String? album;
  final String? artist;
  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (title != null)
          Text(
            title ?? "",
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
          ),
        if (album != null)
          Text(
            album.toString(),
            textAlign: TextAlign.center,
            maxLines: 2,
          ),
        if (artist != null)
          Text(
            artist.toString(),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.labelSmall,
            maxLines: 2,
          ),
      ],
    );
  }
}

class SearchBar extends StatelessWidget {
  const SearchBar(
      {super.key,
      required this.dashboardController,
      required this.toggleOffSearchBar});
  final VoidCallback toggleOffSearchBar;
  final DashboardController dashboardController;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      height: 80,
      child: TextField(
        controller: dashboardController.trackName,
        onChanged: (str) => dashboardController.update(),
        onSubmitted: (str) {
          toggleOffSearchBar();
        },
        autofocus: true,
        decoration: InputDecoration(
            hintText: 'Search Track ...',
            suffixIcon: SizedBox(
              width: 70,
              child: Row(
                children: [
                  if (dashboardController.trackName.text.isNotEmpty)
                    InkWell(
                        onTap: () => dashboardController.trackName.clear(),
                        child: const Icon(Icons.cancel_rounded)),
                  const SizedBox(
                    width: 20,
                  ),
                  if (dashboardController.trackName.text.isNotEmpty)
                    InkWell(
                        onTap: () {
                          toggleOffSearchBar();
                        },
                        child: const Icon(Icons.check_circle)),
                ],
              ),
            )),
      ),
    );
  }
}

class PlayingEqualizer extends StatefulWidget {
  const PlayingEqualizer({
    super.key,
    required this.isPlaying,
    required this.color,
  });

  final bool isPlaying;
  final Color color;

  @override
  State<PlayingEqualizer> createState() => _PlayingEqualizerState();
}

class _PlayingEqualizerState extends State<PlayingEqualizer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    );
    if (widget.isPlaying) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(covariant PlayingEqualizer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isPlaying && !_controller.isAnimating) {
      _controller.repeat(reverse: true);
    } else if (!widget.isPlaying && _controller.isAnimating) {
      _controller.stop();
      _controller.value = 0.0;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 28,
      height: 24,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          final value = widget.isPlaying ? _controller.value : 0.0;
          final heights = [
            8 + (value * 8),
            18 - (value * 7),
            11 + ((1 - value) * 9),
            20 - (value * 8),
          ];

          return Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: List.generate(heights.length, (index) {
              return AnimatedContainer(
                duration: const Duration(milliseconds: 80),
                width: 3,
                height: heights[index],
                decoration: BoxDecoration(
                  color: widget.color,
                  borderRadius: BorderRadius.circular(2),
                ),
              );
            }),
          );
        },
      ),
    );
  }
}

class EqualizerPainter extends CustomPainter {
  EqualizerPainter({
    required this.color,
    required this.isPlaying,
    this.strokeWidth = 4.0,
  });

  final Color color;
  final bool isPlaying;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    if (!isPlaying) return;

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    final barWidth = size.width / 5;
    final maxHeight = size.height;

    for (int i = 0; i < 5; i++) {
      final x = i * barWidth;
      final height = (i + 1) * 4;

      canvas.drawRect(
        Rect.fromLTWH(x, maxHeight - height, barWidth - 2, height.toDouble()),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) {
    return true;
  }
}
