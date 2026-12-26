clc; clear; close all
%% Cargar datos
datos_struct = importdata("excerpt5.txt");
s = datos_struct.data;
eeg = s;

%% Cargar referencia de husos (ground truth)
ref_struct = importdata("Automatic_detection_excerpt5.txt");
ref_husos = ref_struct.data; % [tiempo_inicio, duracion]

%% Parámetros
fs = 200;
N = length(eeg);
t = (0:N-1)/fs;

%% Filtrado pasa-banda (0.5-40 Hz) para eeg
[b,a] = butter(6, [0.5 40]/(fs/2), 'bandpass');
eegfilt = filtfilt(b,a, eeg);
figure(4);freqz(b,a,[],fs); legend("Filtro pasa-banda (0.5-40 Hz)")

%% Señal filtrada
figure(1);
subplot(3,1,1)
plot(t, eegfilt)
xlabel('Tiempo (s)')
ylabel('Amplitud (\muV)')
title('Señal EEG Filtrada')
grid on
figure(2);
subplot(2,1,1)
freqz(b,a,[],fs);

%% Welch para psd
[pxx, f] = pwelch(eegfilt, hamming(1024), 512, [], fs);
figure(1);
subplot(3,1,2)
plot(f, 10*log10(pxx))
xlabel('Frecuencia (Hz)')
ylabel('Potencia (dB/Hz)')
title('Densidad Espectral')
xlim([0 40])
xline([0.5 4 8 12], '--r', {'Delta','Theta','Alfa','Beta'})
grid on

%% Extracción de potencia por bandas
delta = bandpower(eegfilt, fs, [0.5 4]);
theta = bandpower(eegfilt, fs, [4 8]);
alfa = bandpower(eegfilt, fs, [8 12]);
beta = bandpower(eegfilt, fs, [12 30]);
ratio_sueno = delta / alfa;

%% Clasificación
if ratio_sueno > 2
    fase = 'Sueño profundo (N3)';
elseif ratio_sueno > 1
    fase = 'Sueño ligero (N2)';
else
    fase = 'Vigilia o N1';
end

% Espectrograma
figure(1);
subplot(3,1,3)
spectrogram(eegfilt, hamming(1024), 512, [], fs, 'yaxis')
ylim([0 40])
title('Espectrograma')

% Resultados
fprintf('\n===== ANÁLISIS DE SUEÑO =====\n')
fprintf('Delta: %.2f µV²\n', delta)
fprintf('Theta: %.2f µV²\n', theta)
fprintf('Alfa:  %.2f µV²\n', alfa)
fprintf('Beta:  %.2f µV²\n', beta)
fprintf('Ratio Delta/Alfa: %.2f\n', ratio_sueno)
fprintf('Fase detectada: %s\n', fase)
fprintf("Duración señal: %.2f segundos\n", t(end));

%% FILTRADO PARA HUSOS (11–16 Hz)
[b_huso, a_huso] = butter(4, [11 16]/(fs/2), 'bandpass');
eeg_huso = filtfilt(b_huso, a_huso, eeg);
figure(5);
freqz(b_huso,a_huso,[],fs); legend("Filtro para husos (11–16 Hz)");

%% ENVOLVENTE + DETECCIÓN
env = abs(hilbert(eeg_huso));
[pks, locs] = findpeaks(env, 'MinPeakHeight', mean(env)+4*std(env));
husos = [];
for i = 1:length(locs)
    ini = find(env(1:locs(i)) < 0.2*pks(i), 1, 'last');
    fin = locs(i) + find(env(locs(i):end) < 0.2*pks(i), 1, 'first') - 1;
    if isempty(ini), ini = 1; end
    if isempty(fin), fin = length(env); end
    if (fin-ini)/fs >= 0.5 && (fin-ini)/fs <= 2.5
        husos = [husos; ini, fin];
    end
end

% Convertir índices a tiempos
husos_detectados_t = husos / fs; % [inicio_s, fin_s]

fprintf("\n===== DETECCIÓN DE HUSOS =====\n");
fprintf("Husos detectados por el sistema: %d\n", size(husos,1));
fprintf("Husos en la referencia (ground truth): %d\n", size(ref_husos,1));

%% VALIDACIÓN: Comparar con ground truth
tolerancia = 0.5; % ±0.5 segundos

% Extraer tiempos de inicio
tiempos_detectados = husos_detectados_t(:,1);
tiempos_referencia = ref_husos(:,1);

% Inicializar contadores
VP = 0; % Verdaderos Positivos
FP = 0; % Falsos Positivos
FN = 0; % Falsos Negativos

% Rastrear qué husos de referencia fueron detectados
ref_detectada = false(size(tiempos_referencia));

% Para cada huso detectado, verificar si coincide con alguno de referencia
for i = 1:length(tiempos_detectados)
    t_det = tiempos_detectados(i);
    
    % Buscar si hay algún huso de referencia dentro de la tolerancia
    diferencias = abs(tiempos_referencia - t_det);
    [min_diff, idx] = min(diferencias);
    
    if min_diff <= tolerancia && ~ref_detectada(idx)
        VP = VP + 1;
        ref_detectada(idx) = true; % Marcar como detectado
    else
        FP = FP + 1;
    end
end

% Falsos Negativos: husos de referencia que no fueron detectados
FN = sum(~ref_detectada);

% Verdaderos Negativos: no aplicable en este contexto
VN = 0;

%% MÉTRICAS DE RENDIMIENTO
if (VP + FP) > 0
    Precision = VP / (VP + FP);
else
    Precision = 0;
end

if (VP + FN) > 0
    Sensibilidad = VP / (VP + FN); % También llamado Recall
else
    Sensibilidad = 0;
end

if (Precision + Sensibilidad) > 0
    F1_Score = 2 * (Precision * Sensibilidad) / (Precision + Sensibilidad);
else
    F1_Score = 0;
end

%% MOSTRAR RESULTADOS
fprintf("\n===== MATRIZ DE CONFUSIÓN =====\n");
fprintf("Verdaderos Positivos (VP): %d\n", VP);
fprintf("Falsos Positivos (FP): %d\n", FP);
fprintf("Falsos Negativos (FN): %d\n", FN);
fprintf("Verdaderos Negativos (VN): N/A\n");

fprintf("\n===== MÉTRICAS DE RENDIMIENTO =====\n");
fprintf("Precisión: %.2f%% (de los detectados, cuántos son correctos)\n", Precision*100);
fprintf("Sensibilidad (Recall): %.2f%% (de los reales, cuántos detectamos)\n", Sensibilidad*100);
fprintf("F1-Score: %.2f%% (media armónica de precisión y sensibilidad)\n", F1_Score*100);

%% GENERAR MATRIZ DE CONFUSIÓN VISUAL
figure(6);
set(gcf, 'Position', [100, 100, 700, 600]);

% Crear matriz 2x2
matriz_conf = [VP, FP; FN, 0]; % VN no aplica

% Colores personalizados
color_verde = [0.4, 0.7, 0.4]; % Verde para correctos
color_rojo = [0.9, 0.3, 0.3];  % Rojo para errores

% Crear imagen de la matriz
imagesc(matriz_conf);
colormap([color_verde; color_rojo; color_verde]);

% Agregar texto en cada celda
text(1, 1, sprintf('Verdaderos\nPositivos\n\n%d', VP), ...
    'HorizontalAlignment', 'center', 'FontSize', 16, 'FontWeight', 'bold', 'Color', 'w');
text(2, 1, sprintf('Falsos\nPositivos\n\n%d', FP), ...
    'HorizontalAlignment', 'center', 'FontSize', 16, 'FontWeight', 'bold', 'Color', 'w');
text(1, 2, sprintf('Falsos\nNegativos\n\n%d', FN), ...
    'HorizontalAlignment', 'center', 'FontSize', 16, 'FontWeight', 'bold', 'Color', 'w');
text(2, 2, sprintf('Verdaderos\nNegativos\n\nN/A', 0), ...
    'HorizontalAlignment', 'center', 'FontSize', 16, 'FontWeight', 'bold', 'Color', 'w');

% Configurar ejes
set(gca, 'XTick', [1, 2], 'XTickLabel', {'Positivo', 'Negativo'}, ...
    'YTick', [1, 2], 'YTickLabel', {'Positivo', 'Negativo'}, ...
    'FontSize', 14, 'FontWeight', 'bold');

xlabel('VALORES REALES', 'FontSize', 16, 'FontWeight', 'bold');
ylabel('VALORES PREDICCIÓN', 'FontSize', 16, 'FontWeight', 'bold');
title(sprintf('MATRIZ DE CONFUSIÓN\nPrecisión: %.1f%% | Sensibilidad: %.1f%% | F1: %.1f%%', ...
    Precision*100, Sensibilidad*100, F1_Score*100), 'FontSize', 14);

axis equal tight;

%% Graficar detecciones vs referencia
figure(3);
subplot(3,1,1)
plot(t, eeg_huso, 'Color', [0.3 0.3 0.8]); hold on;

% Husos detectados (en rojo)
for i = 1:size(husos,1)
    plot(t(husos(i,1):husos(i,2)), eeg_huso(husos(i,1):husos(i,2)), 'r', 'LineWidth', 2);
end

% Husos de referencia (en verde, con transparencia)
for i = 1:size(ref_husos,1)
    t_ini = ref_husos(i,1);
    t_fin = t_ini + ref_husos(i,2);
    idx_ini = round(t_ini * fs) + 1;
    idx_fin = round(t_fin * fs) + 1;
    if idx_ini < 1, idx_ini = 1; end
    if idx_fin > length(eeg_huso), idx_fin = length(eeg_huso); end
    plot(t(idx_ini:idx_fin), eeg_huso(idx_ini:idx_fin), 'g', 'LineWidth', 1.5);
end

title('Detección de Husos del Sueño: Sistema (rojo) vs Referencia (verde)');
xlabel('Tiempo (s)'); ylabel('Amplitud (\muV)'); grid on;
legend('EEG filtrado (11–16 Hz)', 'Husos detectados', 'Husos referencia');
hold off;

%% Welch para psd
[pxx, f] = pwelch(eeg_huso, hamming(1024), 512, [], fs);
figure(3);
subplot(3,1,2);
plot(f, 10*log10(pxx))
xlabel('Frecuencia (Hz)')
ylabel('Potencia (dB/Hz)')
title('Densidad Espectral')
xlim([0 40])
xline([0.5 4 8 12], '--r', {'Delta','Theta','Alfa','Beta'})
grid on

%% Espectrograma
figure(3);
subplot(3,1,3)
spectrogram(eeg_huso, hamming(1024), 512, [], fs, 'yaxis')
ylim([0 40])
title('Espectrograma')