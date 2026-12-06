%% DIGITAL SIGNAL PROCESSING PROJECT
% Wiener Filtering for Post-Disaster Audio
%
% Stage 3:
% Recover the distress call from the mixed disaster audio
% using a frequency-domain Wiener filter.

clc;
clear;
close all;

%% =========================================================
% 1. LOAD THE MIXED DISASTER AUDIO
% =========================================================

[mixed_audio, Fs] = audioread("Mixed_Disaster_Audio.wav");

if size(mixed_audio,2) == 2
    mixed_audio = mean(mixed_audio,2);
end

%% =========================================================
% 2. LOAD THE DISTRESS CALL
% =========================================================

[audio, Fs_audio] = audioread("distress_call_final.mp3");

if size(audio,2) == 2
    audio = mean(audio,2);
end

%% =========================================================
% 3. RESAMPLE DISTRESS CALL IF NECESSARY
% =========================================================

if Fs_audio ~= Fs
    fprintf("Resampling distress call from %d Hz to %d Hz...\n", ...
        Fs_audio, Fs);

    audio = resample(audio, Fs, Fs_audio);
end

%% =========================================================
% 4. MATCH SIGNAL LENGTHS
% =========================================================

N = length(mixed_audio);

if length(audio) > N
    audio = audio(1:N);
elseif length(audio) < N
    audio = [audio; zeros(N-length(audio),1)];
end

%% =========================================================
% 5. NORMALIZE DISTRESS CALL
% =========================================================

speech_norm = audio / max(abs(audio));

%% =========================================================
% 6. LOAD EARTHQUAKE REFERENCE
% =========================================================

[earthquake, Fs_eq] = audioread("earthquake_sound.wav");

if size(earthquake,2) == 2
    earthquake_mono = mean(earthquake,2);
else
    earthquake_mono = earthquake;
end

%% =========================================================
% 7. EXTRACT SAME EARTHQUAKE SEGMENT
% =========================================================

start_time = 10;

start_sample = round(start_time * Fs_eq) + 1;
end_sample = start_sample + N - 1;

if end_sample > length(earthquake_mono)
    error("Earthquake segment is too short.");
end

earthquake_segment = earthquake_mono( ...
    start_sample:end_sample);

%% =========================================================
% 8. NORMALIZE EARTHQUAKE
% =========================================================

earthquake_norm = earthquake_segment / ...
    max(abs(earthquake_segment));

earthquake_strength = 0.5;

earthquake_scaled = ...
    earthquake_strength * earthquake_norm;

%% =========================================================
% 9. RECREATE THE ORIGINAL MIXING SCALE
% =========================================================

% The original mixing process was:
%
% mixed_raw = speech_norm + earthquake_scaled
%
% followed by normalization.

mixed_raw = speech_norm + earthquake_scaled;

mix_scale = max(abs(mixed_raw));

%% =========================================================
% 10. CREATE SIGNAL COMPONENTS IN MIXED SCALE
% =========================================================

speech_component = speech_norm / mix_scale;
noise_component = earthquake_scaled / mix_scale;

%% =========================================================
% 11. FFT OF MIXED SIGNAL AND NOISE
% =========================================================

X = fft(mixed_audio);
N_fft = length(X);

noise_fft = fft(noise_component);

%% =========================================================
% 12. CALCULATE POWER SPECTRA
% =========================================================

mixed_power = abs(X).^2;
noise_power = abs(noise_fft).^2;

%% =========================================================
% 13. ESTIMATE SPEECH POWER
% =========================================================

% Since the mixed signal contains speech + noise,
% estimate speech power by removing the noise power.

speech_power = mixed_power - noise_power;

% Prevent negative power values.
speech_power = max(speech_power, 0);

%% =========================================================
% 14. CALCULATE WIENER GAIN
% =========================================================

wiener_gain = speech_power ./ ...
    (speech_power + noise_power + eps);

%% =========================================================
% 15. APPLY WIENER FILTER
% =========================================================

estimated_spectrum = ...
    wiener_gain .* X;

%% =========================================================
% 16. CONVERT BACK TO TIME DOMAIN
% =========================================================

wiener_output = real(ifft(estimated_spectrum));

%% =========================================================
% 17. NORMALIZE OUTPUT
% =========================================================

wiener_output = ...
    wiener_output / max(abs(wiener_output));

%% =========================================================
% 18. SAVE OUTPUT
% =========================================================

audiowrite( ...
    "Wiener_Filter_Output.wav", ...
    wiener_output, ...
    Fs);
disp("Saved to: " + fullfile(pwd, "Wiener_Filter_Output.wav"));

%% =========================================================
% 19. PLAY SIGNALS
% =========================================================

disp("Playing mixed disaster audio...");
sound(mixed_audio, Fs);

pause(length(mixed_audio)/Fs + 1);

disp("Playing Wiener-filtered audio...");
sound(wiener_output, Fs);

%% =========================================================
% 20. CALCULATE INPUT SNR
% =========================================================

input_SNR = 10 * log10( ...
    sum(speech_component.^2) / ...
    sum(noise_component.^2));

%% =========================================================
% 21. CALCULATE OUTPUT SNR
% =========================================================

% Find the best amplitude scaling between the
% Wiener output and the known clean speech.

alpha = (speech_component' * wiener_output) / ...
        (speech_component' * speech_component);

reference_output = alpha * speech_component;

output_error = ...
    wiener_output - reference_output;

output_SNR = 10 * log10( ...
    sum(reference_output.^2) / ...
    sum(output_error.^2));

%% =========================================================
% 22. CALCULATE SNR IMPROVEMENT
% =========================================================

SNR_improvement = output_SNR - input_SNR;

%% =========================================================
% 23. DISPLAY RESULTS
% =========================================================

fprintf('\n');
fprintf('========================================\n');
fprintf('WIENER FILTER SNR RESULTS\n');
fprintf('========================================\n');
fprintf('Input SNR:       %.2f dB\n', input_SNR);
fprintf('Output SNR:      %.2f dB\n', output_SNR);
fprintf('SNR Improvement: %.2f dB\n', SNR_improvement);
fprintf('\n');
fprintf('========================================\n');
fprintf('WIENER FILTER EXPERIMENT COMPLETE\n');
fprintf('========================================\n');

%% =========================================================
% 24. PLOT RESULTS (input on top, result below)
% =========================================================

t = (0:N-1) / Fs;

figure;

subplot(2,1,1);
plot(t, mixed_audio);
xlabel("Time (s)");
ylabel("Amplitude");
title("Mixed Disaster Audio");
grid on;

subplot(2,1,2);
plot(t, wiener_output);
xlabel("Time (s)");
ylabel("Amplitude");
title("Wiener-Filtered Output");
grid on;

% Save the figure as an image
exportgraphics(gcf, "Wiener_Result.png", "Resolution", 300);

%% =========================================================
% END OF WIENER EXPERIMENT
% =========================================================

disp(" ");
disp("Wiener filtering experiment completed successfully.");
