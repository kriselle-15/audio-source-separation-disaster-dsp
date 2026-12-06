clc;
clear;
close all;

%% 1. Load the mixed disaster audio
[mixed_audio, Fs] = audioread("Mixed_Disaster_Audio.wav");

if size(mixed_audio,2) == 2
    mixed_audio = mean(mixed_audio,2);
end

N = length(mixed_audio);

%% 2. Load the distress call (used to rebuild the known speech reference)
[audio, Fs_audio] = audioread("distress_call_final.mp3");

if size(audio,2) == 2
    audio = mean(audio,2);
end

% Resample distress call if necessary
if Fs_audio ~= Fs
    fprintf("Resampling distress call from %d Hz to %d Hz...\n", ...
        Fs_audio, Fs);

    audio = resample(audio, Fs, Fs_audio);
end

% Match signal lengths
if length(audio) > N
    audio = audio(1:N);
elseif length(audio) < N
    audio = [audio; zeros(N-length(audio),1)];
end

speech_norm = audio / max(abs(audio));

%% 3. Load the earthquake reference
[earthquake, Fs_eq] = audioread("earthquake_sound.wav");

if Fs ~= Fs_eq
    error("The two audio files have different sampling frequencies.");
end

%% 4. Convert earthquake to mono
if size(earthquake,2) == 2
    earthquake_mono = mean(earthquake,2);
else
    earthquake_mono = earthquake;
end

%% 5. Extract the same earthquake segment
start_time = 10;

start_sample = round(start_time * Fs) + 1;
end_sample = start_sample + N - 1;

earthquake_segment = earthquake_mono(start_sample:end_sample);

%% 6. Normalize earthquake reference
earthquake_norm = earthquake_segment / max(abs(earthquake_segment));

earthquake_strength = 0.5;
earthquake_scaled = earthquake_strength * earthquake_norm;

%% 7. Recreate the original mixing scale
% The original mixing process was:
%
% mixed_raw = speech_norm + earthquake_scaled
%
% followed by normalization. The mixed signal was divided by
% mix_scale, so the earthquake inside the mixture is
% earthquake_scaled / mix_scale.

mixed_raw = speech_norm + earthquake_scaled;
mix_scale = max(abs(mixed_raw));

speech_component = speech_norm / mix_scale;
noise_component = earthquake_scaled / mix_scale;

%% 8. Perform FFT
X = fft(mixed_audio);
N_fft = length(X);

% The noise estimate is in the same scale as the mixed signal
noise_fft = fft(noise_component);

%% 9. Obtain magnitude and phase
mixed_magnitude = abs(X);
noise_magnitude = abs(noise_fft);
mixed_phase = angle(X);

%% 10. Spectral subtraction
estimated_magnitude = mixed_magnitude - noise_magnitude;

% Prevent negative magnitude values
estimated_magnitude = max(estimated_magnitude, 0);

%% 11. Reconstruct signal using original phase
estimated_spectrum = estimated_magnitude .* exp(1j * mixed_phase);

%% 12. Convert back to time domain
spectral_output = real(ifft(estimated_spectrum));

%% 13. Normalize output
spectral_output = spectral_output / max(abs(spectral_output));

%% 14. Save output
audiowrite("Spectral_Subtraction_Output.wav", spectral_output, Fs);
disp("Saved to: " + fullfile(pwd, "Spectral_Subtraction_Output.wav"));

%% 15. Play signals
disp("Playing original mixed audio...");
sound(mixed_audio, Fs);
pause(length(mixed_audio)/Fs + 1);

disp("Playing spectral-subtraction output...");
sound(spectral_output, Fs);

%% 16. Calculate input SNR
% Because the mixture was created from known components,
% the speech and earthquake parts are known exactly.

input_SNR = 10 * log10( ...
    sum(speech_component.^2) / ...
    sum(noise_component.^2));

%% 17. Calculate output SNR
alpha = (speech_component' * spectral_output) / ...
        (speech_component' * speech_component);

reference_output = alpha * speech_component;

output_error = spectral_output - reference_output;

output_SNR = 10 * log10( ...
    sum(reference_output.^2) / ...
    sum(output_error.^2));

%% 18. Calculate improvement
SNR_improvement = output_SNR - input_SNR;

%% 19. Display results
fprintf('\n');
fprintf('========================================\n');
fprintf('SPECTRAL SUBTRACTION SNR RESULTS\n');
fprintf('========================================\n');
fprintf('Input SNR:       %.2f dB\n', input_SNR);
fprintf('Output SNR:      %.2f dB\n', output_SNR);
fprintf('SNR Improvement: %.2f dB\n', SNR_improvement);
fprintf('\n');
fprintf('========================================\n');
fprintf('SPECTRAL SUBTRACTION EXPERIMENT COMPLETE\n');
fprintf('========================================\n');

%% 20. Plot signals (input on top, result below)
t = (0:N-1) / Fs;

figure;

subplot(2,1,1);
plot(t, mixed_audio);
title('Mixed Disaster Audio');
xlabel('Time (s)');
ylabel('Amplitude');
grid on;

subplot(2,1,2);
plot(t, spectral_output);
title('Spectral Subtraction Output');
xlabel('Time (s)');
ylabel('Amplitude');
grid on;

% Save the figure as an image
exportgraphics(gcf, "Spectral_Subtraction_Result.png", "Resolution", 300);
