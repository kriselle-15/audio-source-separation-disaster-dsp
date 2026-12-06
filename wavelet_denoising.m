%% =========================================================
% DSP PROJECT
% Wavelet Denoising of Post-Disaster Audio
%
% =========================================================

clc;
clear;
close all;

%% =========================================================
% 1. LOAD DISTRESS CALL
% =========================================================

[clean_audio, Fs] = audioread("distress_call_final.mp3");

% Convert distress call to mono if necessary
if size(clean_audio,2) == 2
    clean_audio = mean(clean_audio,2);
end

fprintf("Original distress-call sampling frequency: %d Hz\n", Fs);

% Resample distress call to 44.1 kHz to match earthquake audio
target_Fs = 44100;

if Fs ~= target_Fs
    clean_audio = resample(clean_audio, target_Fs, Fs);
    Fs = target_Fs;
end

% Normalize clean speech
clean_audio = clean_audio / max(abs(clean_audio));

fprintf("Distress call loaded.\n");
fprintf("Sampling frequency after resampling: %d Hz\n", Fs);
fprintf("Duration: %.2f seconds\n\n", length(clean_audio)/Fs);

%% =========================================================
% 2. LOAD EARTHQUAKE AUDIO
% =========================================================

[earthquake, Fs_eq] = audioread("earthquake_sound.wav");

fprintf("Earthquake audio loaded.\n");
fprintf("Sampling frequency: %d Hz\n", Fs_eq);
fprintf("Duration: %.2f seconds\n\n", length(earthquake)/Fs_eq);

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
% 5. SELECT EARTHQUAKE SEGMENT
% =========================================================

% We selected 10 seconds as the starting point because
% this portion of the earthquake recording sounded more intense.

start_time = 10;

% Number of samples needed to match the distress call
N = length(clean_audio);

% Convert starting time into sample number
start_sample = round(start_time * Fs) + 1;

% Calculate ending sample
end_sample = start_sample + N - 1;

% Safety check
if end_sample > length(earthquake_mono)
    error("Selected earthquake segment is longer than the recording.");
end

% Extract earthquake segment
earthquake_segment = ...
    earthquake_mono(start_sample:end_sample);

fprintf("Selected earthquake segment:\n");
fprintf("Start time: %.2f seconds\n", start_time);
fprintf("End time: %.2f seconds\n", ...
    start_time + length(clean_audio)/Fs);
fprintf("Duration: %.2f seconds\n\n", ...
    length(earthquake_segment)/Fs);

%% =========================================================
% 6. NORMALIZE EARTHQUAKE SIGNAL
% =========================================================

earthquake_norm = ...
    earthquake_segment / max(abs(earthquake_segment));

%% =========================================================
% 7. SET EARTHQUAKE STRENGTH
% =========================================================

earthquake_strength = 0.5;

earthquake_scaled = ...
    earthquake_strength * earthquake_norm;

%% =========================================================
% 8. CREATE MIXTURE
% =========================================================

% Combine distress speech and earthquake background
mixed_raw = clean_audio + earthquake_scaled;

%% =========================================================
% 9. NORMALIZE MIXTURE
% =========================================================

% Store the scaling factor so that we know exactly
% how the mixture was normalized.
mix_scale = max(abs(mixed_raw));

mixed_audio = mixed_raw / mix_scale;

%% =========================================================
% 10. APPLY WAVELET DENOISING
% =========================================================

denoised_audio = wdenoise( ...
    mixed_audio, ...
    6, ...
    Wavelet="sym4");

%% =========================================================
% 11. SAVE DENOISED AUDIO
% =========================================================

audiowrite( ...
    "Denoised_Distress_Call.wav", ...
    denoised_audio, ...
    Fs);
disp("Saved to: " + fullfile(pwd, "Denoised_Distress_Call.wav"));

%% =========================================================
% 12. PLAY MIXED AUDIO
% =========================================================

disp("Playing mixed disaster audio...");
sound(mixed_audio, Fs);

pause(length(mixed_audio)/Fs + 1);

%% =========================================================
% 13. PLAY DENOISED AUDIO
% =========================================================

disp("Playing wavelet-denoised audio...");
sound(denoised_audio, Fs);

%% =========================================================
% 14. CALCULATE INPUT SNR
% =========================================================

% Because we created the mixture ourselves, we know exactly
% which part is speech and which part is earthquake.

speech_component = clean_audio / mix_scale;
noise_component = earthquake_scaled / mix_scale;

input_SNR = 10 * log10( ...
    sum(speech_component.^2) / ...
    sum(noise_component.^2));

%% =========================================================
% 15. CALCULATE OUTPUT SNR
% =========================================================

% Find the amplitude scaling that best matches the
% denoised signal to the original speech.

alpha = (speech_component' * denoised_audio) / ...
        (speech_component' * speech_component);

reference_output = alpha * speech_component;

output_error = ...
    denoised_audio - reference_output;

output_SNR = 10 * log10( ...
    sum(reference_output.^2) / ...
    sum(output_error.^2));

%% =========================================================
% 16. DISPLAY SNR RESULTS
% =========================================================

fprintf("\n========================================\n");
fprintf("SNR RESULTS\n");
fprintf("========================================\n");
fprintf("Input SNR:       %.2f dB\n", input_SNR);
fprintf("Output SNR:      %.2f dB\n", output_SNR);
fprintf("SNR Improvement: %.2f dB\n", ...
    output_SNR - input_SNR);

%% =========================================================
% 17. CREATE TIME AXIS
% =========================================================

t = (0:length(clean_audio)-1) / Fs;

%% =========================================================
% 18. PLOT MIXED AND DENOISED AUDIO (input on top, result below)
% =========================================================

figure;

subplot(2,1,1);
plot(t, mixed_audio);
xlabel("Time (s)");
ylabel("Amplitude");
title("Mixed Post-Disaster Audio");
grid on;

subplot(2,1,2);
plot(t, denoised_audio);
xlabel("Time (s)");
ylabel("Amplitude");
title("Wavelet-Denoised Audio");
grid on;

% Save the figure as an image
exportgraphics(gcf, "Wavelet_Result.png", "Resolution", 300);

%% =========================================================
% END
% =========================================================

disp(" ");
disp("========================================");
disp("WAVELET EXPERIMENT COMPLETE");
disp("========================================");
