classdef PanTompkinsQRSApp < handle
    properties
        % UI Components
        UIFig
        BtnCargar
        BtnAnalizar
        EdtFS
        EdtDur
        EdtManual
        Tabs
        TabECG; AxECG
        TabProcesamiento; AxBandpass; AxDerivative; AxSquared; AxIntegrated
        TabDeteccion; AxDeteccion
        TabConfusion; AxCM; TblMetrics
        Log

        % Parámetros
        fs = 200;  % Según el paper (200 samples/s)
        duracion = 30;
        manualBeats = 0;

        % Datos
        raw
        t
        
        % Señales del procesamiento Pan-Tompkins
        filtered
        derivative
        squared
        integrated
        
        % Detección
        peaks_integrated
        locs_integrated
        qrs_detected
        qrs_locs
        
        % Umbrales adaptativos
        SPKI; NPKI
        THRESHOLD_I1; THRESHOLD_I2
        
        % Intervalos RR
        rr_intervals
        rr_average
    end

    methods
        %% CONSTRUCTOR
        function app = PanTompkinsQRSApp
            % Crear figura principal
            app.UIFig = uifigure('Name', 'Algoritmo Pan-Tompkins para Detección QRS', ...
                'Position', [50 50 1400 800]);

            % Panel de controles
            pnlTop = uipanel(app.UIFig, 'Title', 'Controles', 'FontWeight', 'bold', ...
                'Position', [10 730 1380 60]);

            app.BtnCargar = uibutton(pnlTop, 'Text', ' Cargar CSV', ...
                'Position', [10 10 120 35], ...
                'ButtonPushedFcn', @(s,e) app.onCargar());

            app.BtnAnalizar = uibutton(pnlTop, 'Text', ' Analizar', ...
                'Position', [140 10 120 35], ...
                'ButtonPushedFcn', @(s,e) app.onAnalizar());

            uilabel(pnlTop, 'Text', 'fs (Hz):', 'Position', [280 18 60 20], ...
                'HorizontalAlignment', 'right');
            app.EdtFS = uieditfield(pnlTop, 'numeric', 'Position', [350 18 70 25], ...
                'Value', app.fs, 'Limits', [1 1000]);

            uilabel(pnlTop, 'Text', 'Duración (s):', 'Position', [440 18 90 20], ...
                'HorizontalAlignment', 'right');
            app.EdtDur = uieditfield(pnlTop, 'numeric', 'Position', [540 18 70 25], ...
                'Value', app.duracion, 'Limits', [1 600]);

            uilabel(pnlTop, 'Text', 'Latidos reales:', 'Position', [630 18 110 20], ...
                'HorizontalAlignment', 'right');
            app.EdtManual = uieditfield(pnlTop, 'numeric', 'Position', [750 18 70 25], ...
                'Value', 0, 'Limits', [0 10000]);

            % Tabs
            app.Tabs = uitabgroup(app.UIFig, 'Position', [10 120 1380 600]);

            % Tab 1: ECG Original
            app.TabECG = uitab(app.Tabs, 'Title', '1. ECG Original');
            app.AxECG = uiaxes(app.TabECG, 'Position', [30 30 1320 530]);
            title(app.AxECG, 'Señal ECG Original');

            % Tab 2: Procesamiento Pan-Tompkins
            app.TabProcesamiento = uitab(app.Tabs, 'Title', '2. Procesamiento PT');
            app.AxBandpass = uiaxes(app.TabProcesamiento, 'Position', [30 310 640 240]);
            app.AxDerivative = uiaxes(app.TabProcesamiento, 'Position', [710 310 640 240]);
            app.AxSquared = uiaxes(app.TabProcesamiento, 'Position', [30 20 640 240]);
            app.AxIntegrated = uiaxes(app.TabProcesamiento, 'Position', [710 20 640 240]);
            title(app.AxBandpass, 'Filtro Pasa-Banda (5-12 Hz)');
            title(app.AxDerivative, 'Derivada');
            title(app.AxSquared, 'Elevado al Cuadrado');
            title(app.AxIntegrated, 'Integración Ventana Móvil');

            % Tab 3: Detección
            app.TabDeteccion = uitab(app.Tabs, 'Title', '3. Detección QRS');
            app.AxDeteccion = uiaxes(app.TabDeteccion, 'Position', [30 30 1320 530]);
            title(app.AxDeteccion, 'Detección de Complejos QRS');

            % Tab 4: Matriz de Confusión
            app.TabConfusion = uitab(app.Tabs, 'Title', '4. Evaluación');
            app.AxCM = uiaxes(app.TabConfusion, 'Position', [60 150 600 380]);
            app.TblMetrics = uitable(app.TabConfusion, 'Position', [720 180 600 350], ...
                'ColumnName', {'Métrica', 'Valor'}, 'Data', cell(6, 2));

            % Log
            app.Log = uitextarea(app.UIFig, 'Position', [10 10 1380 100], ...
                'Editable', 'off', 'Value', ' Listo. Carga un archivo CSV para comenzar.');
        end

        %% CARGAR ARCHIVO
        function onCargar(app)
            [file, path] = uigetfile({'*.csv', 'Archivos CSV'}, 'Seleccionar ECG');
            if isequal(file, 0), return; end
            
            try
                T = readtable(fullfile(path, file));
                app.raw = table2array(T(:, 2));
                app.log(sprintf('✅ Archivo cargado: %s (%d muestras)', file, numel(app.raw)));
            catch ME
                app.log(sprintf('❌ Error al cargar: %s', ME.message));
            end
        end

        %% ANALIZAR CON PAN-TOMPKINS
        function onAnalizar(app)
            if isempty(app.raw)
                app.log('⚠️ Primero carga un archivo CSV.');
                return;
            end

            % Actualizar parámetros
            app.fs = app.EdtFS.Value;
            app.duracion = app.EdtDur.Value;
            app.manualBeats = app.EdtManual.Value;

            % Recortar señal
            n_samples = min(numel(app.raw), app.fs * app.duracion);
            ecg = app.raw(1:n_samples);
            app.t = (0:n_samples-1) / app.fs;

            app.log(' Iniciando algoritmo Pan-Tompkins...');

            % ===== PASO 1: FILTRO PASA-BANDA =====
            app.filtered = app.bandpassFilter(ecg);
            app.log('   ✓ Filtro pasa-banda aplicado (5-12 Hz)');

            % ===== PASO 2: DERIVADA =====
            app.derivative = app.differentiator(app.filtered);
            app.log('   ✓ Derivada calculada');

            % ===== PASO 3: ELEVAR AL CUADRADO =====
            app.squared = app.derivative .^ 2;
            app.log('   ✓ Señal elevada al cuadrado');

            % ===== PASO 4: INTEGRACIÓN VENTANA MÓVIL =====
            app.integrated = app.movingWindowIntegration(app.squared);
            app.log('   ✓ Integración de ventana móvil aplicada');

            % ===== PASO 5: DETECCIÓN DE PICOS Y UMBRALES ADAPTATIVOS =====
            app.detectQRS();
            app.log(sprintf('   ✓ Detección completada: %d complejos QRS detectados', ...
                length(app.qrs_locs)));

            % Graficar resultados
            app.plotECG();
            app.plotProcessing();
            app.plotDetection();
            app.plotConfusion();

            app.log('✅ Análisis completado con éxito.');
        end

        %% FILTRO PASA-BANDA (según paper)
        function filtered = bandpassFilter(app, signal)
            % Filtro pasa-banda usando funciones nativas de MATLAB
            % Más estable que la implementación manual

            % Diseñar filtro Butterworth de 4to orden, 5-12 Hz
            fc_low = 5;   % Hz
            fc_high = 12; % Hz
            order = 4;

            [b, a] = butter(order, [fc_low fc_high]/(app.fs/2), 'bandpass');

            % Aplicar filtro de fase cero (sin desfase)
            filtered = filtfilt(b, a, signal);
        end

        %% DERIVADA (ecuación 9 del paper)
        function deriv = differentiator(app, signal)
            % y(nT) = (1/8T)[-x(nT-2T) - 2x(nT-T) + 2x(nT+T) + x(nT+2T)]
            
            N = length(signal);
            deriv = zeros(N, 1);
            T = 1/app.fs;
            
            for n = 3:N-2
                deriv(n) = (1/(8*T)) * (-signal(n-2) - 2*signal(n-1) + ...
                    2*signal(n+1) + signal(n+2));
            end
        end

        %% INTEGRACIÓN VENTANA MÓVIL (ecuación 11 del paper)
        function integrated = movingWindowIntegration(app, signal)
            % y(nT) = (1/N)[x(nT-(N-1)T) + x(nT-(N-2)T) + ... + x(nT)]
            
            % Ancho de ventana: aproximadamente el ancho del QRS más ancho
            % Para fs=200 Hz, usar 30 muestras (150 ms) según el paper
            window_width = round(0.150 * app.fs);  % 150 ms
            
            N = length(signal);
            integrated = zeros(N, 1);
            
            for n = window_width:N
                integrated(n) = sum(signal(n-window_width+1:n)) / window_width;
            end
        end

        %% DETECCIÓN QRS CON UMBRALES ADAPTATIVOS
        function detectQRS(app)
            % Inicialización de umbrales (Learning Phase 1)
            signal_i = app.integrated;
            N = length(signal_i);
            
            % Encontrar picos en señal integrada
            [pks, locs] = findpeaks(signal_i);
            
            if isempty(pks)
                app.log('⚠️ No se encontraron picos en la señal integrada.');
                app.qrs_locs = [];
                return;
            end
            
            % Fase de aprendizaje inicial (2 segundos según paper)
            learning_samples = min(2 * app.fs, length(locs));
            learning_peaks = pks(1:min(learning_samples, length(pks)));
            
            % Inicializar estimaciones
            app.SPKI = max(learning_peaks) * 0.5;
            app.NPKI = mean(learning_peaks) * 0.3;
            app.THRESHOLD_I1 = app.NPKI + 0.25 * (app.SPKI - app.NPKI);
            app.THRESHOLD_I2 = 0.5 * app.THRESHOLD_I1;
            
            % Detección de QRS
            qrs_candidates = [];
            rr_buffer = [];
            
            % Período refractario: 200 ms
            refractory_period = 0.200 * app.fs;
            last_qrs = 0;
            
            for i = 1:length(locs)
                peak_val = pks(i);
                peak_loc = locs(i);
                
                % Verificar período refractario
                if (peak_loc - last_qrs) < refractory_period
                    continue;
                end
                
                % Clasificar como señal o ruido
                if peak_val > app.THRESHOLD_I1
                    % Pico de señal (QRS)
                    qrs_candidates(end+1) = peak_loc;
                    
                    % Actualizar SPKI (ecuación 12)
                    app.SPKI = 0.125 * peak_val + 0.875 * app.SPKI;
                    
                    % Actualizar RR intervals
                    if ~isempty(rr_buffer)
                        rr_buffer(end+1) = (peak_loc - last_qrs) / app.fs;
                        if length(rr_buffer) > 8
                            rr_buffer(1) = [];
                        end
                    else
                        rr_buffer = [(peak_loc - last_qrs) / app.fs];
                    end
                    
                    last_qrs = peak_loc;
                    
                elseif peak_val > app.THRESHOLD_I2 && ~isempty(rr_buffer)
                    % Posible QRS perdido (búsqueda hacia atrás)
                    avg_rr = mean(rr_buffer);
                    if (peak_loc - last_qrs) / app.fs > 1.66 * avg_rr
                        qrs_candidates(end+1) = peak_loc;
                        
                        % Actualizar con factor mayor (ecuación 16)
                        app.SPKI = 0.25 * peak_val + 0.75 * app.SPKI;
                        
                        last_qrs = peak_loc;
                    else
                        % Es ruido
                        app.NPKI = 0.125 * peak_val + 0.875 * app.NPKI;
                    end
                else
                    % Pico de ruido (ecuación 13)
                    app.NPKI = 0.125 * peak_val + 0.875 * app.NPKI;
                end
                
                % Actualizar umbrales (ecuaciones 14, 15)
                app.THRESHOLD_I1 = app.NPKI + 0.25 * (app.SPKI - app.NPKI);
                app.THRESHOLD_I2 = 0.5 * app.THRESHOLD_I1;
            end
            
            % Buscar picos en señal filtrada en las ubicaciones detectadas
            app.qrs_locs = [];
            window = round(0.150 * app.fs);  % Ventana de búsqueda ±150ms
            
            for loc = qrs_candidates
                start_idx = max(1, loc - window);
                end_idx = min(length(app.filtered), loc + window);
                
                [~, local_max] = max(abs(app.filtered(start_idx:end_idx)));
                app.qrs_locs(end+1) = start_idx + local_max - 1;
            end
            
            app.qrs_locs = unique(app.qrs_locs);
            app.qrs_detected = app.filtered(app.qrs_locs);
        end

        %% GRAFICAR ECG ORIGINAL
        function plotECG(app)
            cla(app.AxECG);
            plot(app.AxECG, app.t, app.raw(1:length(app.t)), 'b', 'LineWidth', 1);
            xlabel(app.AxECG, 'Tiempo (s)');
            ylabel(app.AxECG, 'Amplitud');
            title(app.AxECG, 'Señal ECG Original');
            grid(app.AxECG, 'on');
        end

        %% GRAFICAR ETAPAS DE PROCESAMIENTO
        function plotProcessing(app)
            % Filtro pasa-banda
            cla(app.AxBandpass);
            plot(app.AxBandpass, app.t, app.filtered, 'b');
            xlabel(app.AxBandpass, 'Tiempo (s)');
            ylabel(app.AxBandpass, 'Amplitud');
            title(app.AxBandpass, 'Filtro Pasa-Banda (5-12 Hz)');
            grid(app.AxBandpass, 'on');

            % Derivada
            cla(app.AxDerivative);
            plot(app.AxDerivative, app.t, app.derivative, 'g');
            xlabel(app.AxDerivative, 'Tiempo (s)');
            ylabel(app.AxDerivative, 'Amplitud');
            title(app.AxDerivative, 'Derivada');
            grid(app.AxDerivative, 'on');

            % Señal al cuadrado
            cla(app.AxSquared);
            plot(app.AxSquared, app.t, app.squared, 'r');
            xlabel(app.AxSquared, 'Tiempo (s)');
            ylabel(app.AxSquared, 'Amplitud²');
            title(app.AxSquared, 'Señal Elevada al Cuadrado');
            grid(app.AxSquared, 'on');

            % Señal integrada
            cla(app.AxIntegrated);
            plot(app.AxIntegrated, app.t, app.integrated, 'm', 'LineWidth', 1.5);
            hold(app.AxIntegrated, 'on');
            yline(app.AxIntegrated, app.THRESHOLD_I1, '--r', 'Umbral 1', 'LineWidth', 1.5);
            yline(app.AxIntegrated, app.THRESHOLD_I2, '--g', 'Umbral 2', 'LineWidth', 1.5);
            xlabel(app.AxIntegrated, 'Tiempo (s)');
            ylabel(app.AxIntegrated, 'Amplitud');
            title(app.AxIntegrated, 'Integración Ventana Móvil + Umbrales');
            legend(app.AxIntegrated, 'Señal Integrada', 'Threshold I1', 'Threshold I2');
            grid(app.AxIntegrated, 'on');
        end

        %% GRAFICAR DETECCIÓN
        function plotDetection(app)
            cla(app.AxDeteccion);
            plot(app.AxDeteccion, app.t, app.filtered, 'b', 'LineWidth', 1);
            hold(app.AxDeteccion, 'on');
            
            if ~isempty(app.qrs_locs)
                plot(app.AxDeteccion, app.t(app.qrs_locs), app.qrs_detected, ...
                    'ro', 'MarkerSize', 8, 'MarkerFaceColor', 'r');
            end
            
            xlabel(app.AxDeteccion, 'Tiempo (s)');
            ylabel(app.AxDeteccion, 'Amplitud');
            title(app.AxDeteccion, sprintf('Detección de Complejos QRS (%d detectados)', ...
                length(app.qrs_locs)));
            legend(app.AxDeteccion, 'ECG Filtrado', 'QRS Detectado');
            grid(app.AxDeteccion, 'on');
        end

        %% MATRIZ DE CONFUSIÓN
        function plotConfusion(app)
            detected = length(app.qrs_locs);
            real = app.manualBeats;

            if real == 0
                app.log('⚠️ No se especificó número de latidos reales. Usando detectados como referencia.');
                TP = detected;
                FP = 0;
                FN = 0;
            else
                TP = min(detected, real);
                FP = max(0, detected - real);
                FN = max(0, real - detected);
            end
            TN = 0;

            % Graficar matriz
            cla(app.AxCM);
            CM = [TP FP; FN TN];
            imagesc(app.AxCM, [1 0; 0 1]);
            colormap(app.AxCM, [0 0.7 0; 1 0.3 0.3]);
            set(app.AxCM, 'XTick', 1:2, 'XTickLabel', {'Positivo', 'Negativo'}, ...
                'YTick', 1:2, 'YTickLabel', {'Positivo', 'Negativo'}, 'YDir', 'normal');
            xlabel(app.AxCM, 'Valor Real');
            ylabel(app.AxCM, 'Valor Predicho');
            title(app.AxCM, 'Matriz de Confusión - Detección Pan-Tompkins');

            % Añadir texto
            labels = {'VP (True Pos)', 'FP (False Pos)'; 'FN (False Neg)', 'VN (True Neg)'};
            for i = 1:2
                for j = 1:2
                    text(app.AxCM, j, i, sprintf('%s\n%d', labels{i,j}, CM(i,j)), ...
                        'HorizontalAlignment', 'center', 'Color', 'w', ...
                        'FontWeight', 'bold', 'FontSize', 11);
                end
            end

            % Calcular métricas
            precision = TP / max(TP + FP, eps);
            recall = TP / max(TP + FN, eps);
            F1 = 2 * precision * recall / max(precision + recall, eps);
            accuracy = (TP + TN) / max(TP + TN + FP + FN, eps);
            error_rate = 1 - accuracy;

            % Tabla de métricas
            app.TblMetrics.Data = {
                'QRS Detectados', detected;
                'QRS Reales (manual)', real;
                'Precisión', sprintf('%.4f (%.2f%%)', precision, precision*100);
                'Recall (Sensibilidad)', sprintf('%.4f (%.2f%%)', recall, recall*100);
                'F1-Score', sprintf('%.4f', F1);
                'Tasa de Error', sprintf('%.4f (%.2f%%)', error_rate, error_rate*100);
            };
        end

        %% UTILIDAD LOG
        function log(app, msg)
            app.Log.Value = [app.Log.Value; string(msg)];
            scroll(app.Log, 'bottom');
            drawnow;
        end
    end
end