import 'package:anime_themes_player/views/online_video_player.dart';
import 'package:anime_themes_player/widgets/progress_indicator_button.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:just_audio/just_audio.dart';

class PlayerButtons extends StatelessWidget {
  const PlayerButtons(this._audioPlayer, {Key? key, this.videoMode = false})
      : super(key: key);
  final AudioPlayer _audioPlayer;
  final bool videoMode;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Row(
            mainAxisSize: MainAxisSize.max,
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              StreamBuilder<bool>(
                stream: _audioPlayer.shuffleModeEnabledStream,
                builder: (context, snapshot) {
                  return _shuffleButton(context, snapshot.data ?? false,
                      iconSize: 24.0);
                },
              ),
              StreamBuilder<SequenceState?>(
                stream: _audioPlayer.sequenceStateStream,
                builder: (_, __) {
                  return _previousButton(iconSize: 24.0);
                },
              ),
              if (!videoMode)
                StreamBuilder<PlayerState>(
                  stream: _audioPlayer.playerStateStream,
                  builder: (_, snapshot) {
                    final playerState = snapshot.data;
                    if (playerState == null) {
                      return const SizedBox.shrink();
                    }
                    return _playPauseButton(playerState, iconSize: 24.0);
                  },
                ),
              StreamBuilder<SequenceState?>(
                stream: _audioPlayer.sequenceStateStream,
                builder: (_, __) {
                  return _nextButton(iconSize: 24.0);
                },
              ),
              StreamBuilder<LoopMode>(
                stream: _audioPlayer.loopModeStream,
                builder: (context, snapshot) {
                  return _repeatButton(context,
                      snapshot.data ?? LoopMode.off,
                      iconSize: 24.0);
                },
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _playPauseButton(PlayerState playerState, {double iconSize = 28.0}) {
    final processingState = playerState.processingState;
    if (processingState == ProcessingState.loading ||
        processingState == ProcessingState.buffering) {
      return Container(
        margin: const EdgeInsets.all(8.0),
        width: 25.0,
        height: 25.0,
        child: const ProgressIndicatorButton(
          radius: 12,
        ),
      );
    } else if (_audioPlayer.playing != true) {
      return IconButton(
        icon: const Icon(Icons.play_arrow),
        iconSize: iconSize,
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints.tightFor(width: 42, height: 42),
        onPressed: _audioPlayer.play,
      );
    } else if (processingState != ProcessingState.completed) {
      return IconButton(
        icon: const Icon(Icons.pause),
        iconSize: iconSize,
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints.tightFor(width: 42, height: 42),
        onPressed: _audioPlayer.pause,
      );
    } else {
      return IconButton(
        icon: const Icon(Icons.replay),
        iconSize: iconSize,
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints.tightFor(width: 42, height: 42),
        onPressed: () => _audioPlayer.seek(Duration.zero,
            index: _audioPlayer.effectiveIndices?.first),
      );
    }
  }

  Widget _shuffleButton(BuildContext context, bool isEnabled,
      {double iconSize = 28.0}) {
    return IconButton(
      icon: isEnabled
          ? const Icon(
              Icons.shuffle_on_rounded,
            )
          : const Icon(Icons.shuffle_rounded),
      iconSize: iconSize,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints.tightFor(width: 42, height: 42),
      onPressed: () async {
        final enable = !isEnabled;
        if (enable) {
          await _audioPlayer.shuffle();
        }
        await _audioPlayer.setShuffleModeEnabled(enable);
      },
    );
  }

  Widget _previousButton({double iconSize = 28.0}) {
    return IconButton(
      icon: const Icon(Icons.skip_previous),
      iconSize: iconSize,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints.tightFor(width: 42, height: 42),
      onPressed: () async {
        if (_audioPlayer.hasPrevious) {
          if (videoMode) {
            Get.find<GlobalKey<OnlineVideoPlayerState>>()
                .currentState
                ?.player
                .pause();
          }
          await _audioPlayer.seekToPrevious();
          if (videoMode) {
            await Get.find<GlobalKey<OnlineVideoPlayerState>>()
                .currentState
                ?.setDataSource(index: _audioPlayer.currentIndex);
            Get.find<GlobalKey<OnlineVideoPlayerState>>()
                .currentState
                ?.player
                .play();
          }
        }
      },
    );
  }

  Widget _nextButton({double iconSize = 28.0}) {
    return IconButton(
      icon: const Icon(Icons.skip_next),
      iconSize: iconSize,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints.tightFor(width: 42, height: 42),
      onPressed: () async {
        if (_audioPlayer.hasNext) {
          if (videoMode) {
            Get.find<GlobalKey<OnlineVideoPlayerState>>()
                .currentState
                ?.player
                .pause();
          }
          await _audioPlayer.seekToNext();
          if (videoMode) {
            await Get.find<GlobalKey<OnlineVideoPlayerState>>()
                .currentState
                ?.setDataSource(index: _audioPlayer.currentIndex);
            Get.find<GlobalKey<OnlineVideoPlayerState>>()
                .currentState
                ?.player
                .play();
          }
        }
      },
    );
  }

  Widget _repeatButton(BuildContext context, LoopMode loopMode,
      {double iconSize = 28.0}) {
    final icons = [
      const Icon(
        Icons.repeat_rounded,
      ),
      const Icon(
        Icons.repeat_on_rounded,
      ),
      const Icon(Icons.repeat_one_on_rounded),
    ];
    const cycleModes = [
      LoopMode.off,
      LoopMode.all,
      LoopMode.one,
    ];
    final index = cycleModes.indexOf(loopMode);
    return IconButton(
      icon: icons[index],
      iconSize: iconSize,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints.tightFor(width: 42, height: 42),
      onPressed: () {
        _audioPlayer.setLoopMode(
            cycleModes[(cycleModes.indexOf(loopMode) + 1) % cycleModes.length]);
      },
    );
  }
}
