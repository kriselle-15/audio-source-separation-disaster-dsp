%% DIGITAL SIGNAL PROCESSING PROJECT
% Audio Source Separation for Post-Disaster Communication
%
% Stage 1:
% Create a controlled post-disaster audio mixture using
% a distress call and an earthquake background recording.

clc;
clear;
close all;

%% =========================================================
% 1. LOAD THE DISTRESS CALL
% =========================================================

[audio, Fs] = audioread("distress_call_final.mp3");

% Convert distress call to mono if necessary
if size(audio,2) == 2
    audio = mean(audio,2);
end

% Resample distress call to 44.1 kHz to match earthquake audio
target_Fs = 44100;

if Fs ~= target_Fs
    audio = resample(audio, target_Fs, Fs);
    Fs = target_Fs;
end

fprintf("========================================\n");
fprintf("DISTRESS CALL\n");
fprintf("========================================\n");
fprintf("Sampling frequency: %d Hz\n", Fs);
fprintf("Number of samples: %d\n", length(audio));
fprintf("Duration: %.2f seconds\n", length(audio)/Fs);
fprintf("Number of channels: %d\n\n", size(audio,2));

%% =========================================================
% 2. LOAD THE EARTHQUAKE BACKGROUND
% =========================================================

[earthquake, Fs_eq] = audioread("earthquake_sound.wav");

fprintf("========================================\n");
fprintf("EARTHQUAKE AUDIO\n");
fprintf("========================================\n");
fprintf("Sampling frequency: %d Hz\n", Fs_eq);
fprintf("Number of samples: %d\n", length(earthquake));
fprintf("Duration: %.2f seconds\n", length(earthquake)/Fs_eq);
fprintf("Number of channels: %d\n\n", size(earthquake,2));

%% =========================================================
% 3. CHECK SAMPLING FREQUENCIES
% =========================================================

if Fs ~= Fs_eq
    error("The two audio files have different sampling frequencies.");
end

%% =========================================================
% 4. CONVERT EARTHQUAKE AUDIO TO MONO
% =========================================================

if size(earthquake,2) == 2
    earthquake_mono = mean(earthquake,2);
else
    earthquake_mono = earthquake;
end

%% =========================================================
% 5. SELECT A SECTION OF THE EARTHQUAKE AUDIO
% =========================================================

% We want the more intense section of the earthquake recording.
% The selected section will have exactly the same duration
% as the distress call.

start_time = 10;   % Starting time in seconds

segment_duration = length(audio) / Fs;

% Convert starting time into sample number
start_sample = round(start_time * Fs_eq) + 1;

% Number of samples required
num_samples = length(audio);

% Calculate ending sample
end_sample = start_sample + num_samples - 1;

% Make sure we don't go beyond the earthquake recording
if end_sample > length(earthquake_mono)
    error("Selected earthquake segment extends beyond the recording.");
end

% Extract the selected earthquake segment
earthquake_segment = earthquake_mono( ...
    start_sample:end_sample);

fprintf("========================================\n");
fprintf("SELECTED EARTHQUAKE SEGMENT\n");
fprintf("========================================\n");
fprintf("Starting time: %.2f seconds\n", start_time);
fprintf("Ending time: %.2f seconds\n", ...
    start_time + segment_duration);
fprintf("Duration: %.2f seconds\n\n", ...
    length(earthquake_segment)/Fs_eq);

%% =========================================================
% 6. NORMALIZE THE SIGNALS
% =========================================================

% Normalize the distress call
speech_norm = audio / max(abs(audio));

% Normalize the earthquake segment
earthquake_norm = earthquake_segment / ...
    max(abs(earthquake_segment));

%% =========================================================
% 7. CONTROL EARTHQUAKE BACKGROUND LEVEL
% =========================================================

% This controls how strongly the earthquake sound
% appears in the final mixture.

earthquake_strength = 0.5;

earthquake_scaled = ...
    earthquake_strength * earthquake_norm;

%% =========================================================
% 8. CREATE THE MIXED DISASTER AUDIO
% =========================================================

mixed_audio = speech_norm + earthquake_scaled;

%% =========================================================
% 9. PREVENT CLIPPING
% =========================================================

mixed_audio = mixed_audio / max(abs(mixed_audio));

%% =========================================================
% 10. PLAY THE AUDIO SIGNALS
% =========================================================

disp("Playing clean distress call...");
sound(speech_norm, Fs);
pause(length(speech_norm)/Fs + 1);

disp("Playing selected earthquake segment...");
sound(earthquake_scaled, Fs);
pause(length(earthquake_scaled)/Fs + 1);

disp("Playing mixed post-disaster audio...");
sound(mixed_audio, Fs);

%% =========================================================
% 11. SAVE THE MIXED AUDIO
% =========================================================

audiowrite( ...
    "Mixed_Disaster_Audio.wav", ...
    mixed_audio, ...
    Fs);

disp(" ");
disp("Mixed audio saved as:");
disp("Mixed_Disaster_Audio.wav");

%% =========================================================
% 12. CREATE TIME AXES
% =========================================================

t = (0:length(speech_norm)-1) / Fs;

%% =========================================================
% 13. PLOT CLEAN DISTRESS CALL
% =========================================================

figure;
plot(t, speech_norm);
xlabel("Time (s)");
ylabel("Amplitude");
title("Clean Distress Call");
grid on;

%% =========================================================
% 14. PLOT EARTHQUAKE BACKGROUND
% =========================================================

figure;
plot(t, earthquake_scaled);
xlabel("Time (s)");
ylabel("Amplitude");
title("Selected Earthquake Background");
grid on;

%% =========================================================
% 15. PLOT MIXED POST-DISASTER AUDIO
% =========================================================

figure;
plot(t, mixed_audio);
xlabel("Time (s)");
ylabel("Amplitude");
title("Mixed Post-Disaster Audio");
grid on;

%% =========================================================
% END OF STAGE 1
% =========================================================

disp(" ");
disp("========================================");
disp("STAGE 1 COMPLETE");
disp("========================================");
disp("Clean speech + earthquake background");
disp("have been successfully mixed.");
