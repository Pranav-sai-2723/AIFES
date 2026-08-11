%% Speech Enhancement using Spectral Subtraction
clear; clc; close all;

%% Step 1: Load the noisy audio file
filename = 'car0db.wav';   % change this to your file name
[y, fs] = audioread(filename);

% If stereo, convert to mono
if size(y,2) > 1
    y = mean(y,2);
end

%% Step 2: Frame parameters
frameLength = round(0.025 * fs);   % 25 ms frames
frameShift  = round(0.010 * fs);   % 10 ms shift (overlap)
window = hamming(frameLength);

numFrames = floor((length(y) - frameLength) / frameShift) + 1;

%% Step 3: Estimate noise from first few frames (assumed silence/noise only)
noiseFrames = 6;   % first 6 frames used as noise estimate
noiseSpectrum = zeros(frameLength, 1);

for i = 1:noiseFrames
    startIdx = (i-1)*frameShift + 1;
    frame = y(startIdx:startIdx+frameLength-1) .* window;
    noiseSpectrum = noiseSpectrum + abs(fft(frame));
end
noiseSpectrum = noiseSpectrum / noiseFrames;

%% Step 4: Apply spectral subtraction frame by frame
outputSignal = zeros(length(y),1);

for i = 1:numFrames
    startIdx = (i-1)*frameShift + 1;
    frame = y(startIdx:startIdx+frameLength-1) .* window;
    
    frameFFT = fft(frame);
    magFrame = abs(frameFFT);
    phaseFrame = angle(frameFFT);
    
    alpha = 2;    % oversubtraction factor (subtract a bit extra)
beta = 0.08;    % spectral floor (keep a tiny bit instead of dead zero)

cleanMag = magFrame - alpha * noiseSpectrum;
cleanMag = max(cleanMag, beta * noiseSpectrum);   % floor instead of hard zero
    
    % Reconstruct frame
    cleanFFT = cleanMag .* exp(1j*phaseFrame);
    cleanFrame = real(ifft(cleanFFT));
    
    % Overlap-add
    outputSignal(startIdx:startIdx+frameLength-1) = ...
        outputSignal(startIdx:startIdx+frameLength-1) + cleanFrame;
end

%% Step 5: Normalize and save output
outputSignal = outputSignal / max(abs(outputSignal));
audiowrite('cleaned_output.wav', outputSignal, fs);

%% Step 6: Plot before vs after waveform
figure;
subplot(2,1,1);
plot(y); title('Noisy Signal (Before)'); xlabel('Samples'); ylabel('Amplitude');

subplot(2,1,2);
plot(outputSignal); title('Cleaned Signal (After)'); xlabel('Samples'); ylabel('Amplitude');

%% Step 7: Plot spectrograms before vs after
figure;
subplot(2,1,1);
spectrogram(y, 256, 128, 256, fs, 'yaxis');
title('Spectrogram - Noisy (Before)');

subplot(2,1,2);
spectrogram(outputSignal, 256, 128, 256, fs, 'yaxis');
title('Spectrogram - Cleaned (After)');

%% Step 8: Play sounds (optional, run separately if needed)
disp('Playing noisy audio...');
soundsc(y, fs);
pause(length(y)/fs + 1);

disp('Playing cleaned audio...');
soundsc(outputSignal, fs);