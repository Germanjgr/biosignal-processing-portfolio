
classdef AnalisisHRVApp < handle
    properties
        % UI
        UIFig
        BtnCargar
        BtnAnalizar
        EdtFS
        EdtDur
        EdtManual
        Tabs
        TabECG; AxECG
        TabTiempo; AxHist; AxPoincare
        TabFrecuencia; AxPSD
        TabWavelet; AxCWT
        TabConfusion; AxCM; TblMetrics
        Log

        % Datos
        fs = 500;  
        duracion = 200;  
        manualBeats = 0;

        raw; filtered; t
        pks; locs
        rr_s; rr_ms; HR
        sdnn; rmssd; pnn50; nn50
        f; psd; lf_power; hf_power; tp; lf_hf; lf_nu; hf_nu
        rr_interp; t_interp; fs_interp = 4;
    end

    methods
        %% CONSTRUCTOR DE LA APP
        function app = AnalisisHRVApp
            % ---------- FIGURA PRINCIPAL ----------
            app.UIFig = uifigure('Name','Análisis HRV','Position',[100 50 1200 750]);

            % ---------- PANEL SUPERIOR (Controles) ----------
            pnlTop = uipanel(app.UIFig,'Title','Controles','FontWeight','bold',...
                'Position',[10 690 1180 60]);

            % Botones
            app.BtnCargar = uibutton(pnlTop,'Text','Cargar CSV',...
                'Position',[10 10 100 30],...
                'ButtonPushedFcn',@(s,e)app.onCargar());

            app.BtnAnalizar = uibutton(pnlTop,'Text','Analizar',...
                'Position',[120 10 100 30],...
                'ButtonPushedFcn',@(s,e)app.onAnalizar());

            % Campos numéricos
            uilabel(pnlTop,'Text','fs (Hz):','Position',[240 15 60 20],'HorizontalAlignment','right');
            app.EdtFS = uieditfield(pnlTop,'numeric','Position',[310 15 60 25],'Value',app.fs);

            uilabel(pnlTop,'Text','Duración (s):','Position',[390 15 90 20],'HorizontalAlignment','right');
            app.EdtDur = uieditfield(pnlTop,'numeric','Position',[490 15 60 25],'Value',app.duracion);

            uilabel(pnlTop,'Text','# Latidos reales (manual):','Position',[570 15 180 20],'HorizontalAlignment','right');
            app.EdtManual = uieditfield(pnlTop,'numeric','Position',[760 15 60 25],'Value',0);

            %% GRUPO DE TABS
            app.Tabs = uitabgroup(app.UIFig,'Position',[10 120 1180 560]);

            % Pestaña ECG 
            app.TabECG = uitab(app.Tabs,'Title','ECG');
            app.AxECG = uiaxes(app.TabECG,'Position',[30 40 1100 480]);
            title(app.AxECG,'ECG Filtrado con Picos R');

            % Pestaña Tiempo 
            app.TabTiempo = uitab(app.Tabs,'Title','Tiempo');
            app.AxHist = uiaxes(app.TabTiempo,'Position',[40 310 520 250]);
            app.AxPoincare = uiaxes(app.TabTiempo,'Position',[640 310 520 250]);
            title(app.AxHist,'Histograma R-R'); 
            title(app.AxPoincare,'Diagrama de Poincaré');

            %  Pestaña Frecuencia 
            app.TabFrecuencia = uitab(app.Tabs,'Title','Frecuencia');
            app.AxPSD = uiaxes(app.TabFrecuencia,'Position',[30 40 1100 480]);

            %  Pestaña Wavelet 
            app.TabWavelet = uitab(app.Tabs,'Title','Wavelet');
            app.AxCWT = uiaxes(app.TabWavelet,'Position',[40 40 1100 500]);
            title(app.AxCWT,'CWT de HRV');

            %  Pestaña Matriz de Confusión 
            app.TabConfusion = uitab(app.Tabs,'Title','Matriz de Confusión');
            app.AxCM = uiaxes(app.TabConfusion,'Position',[60 240 520 380]);
            app.TblMetrics = uitable(app.TabConfusion,'Position',[640 280 480 300],...
                'ColumnName',{'Métrica','Valor'},'Data',cell(5,2));

            % LOG INFERIOR 
            app.Log = uitextarea(app.UIFig,'Position',[10 10 1180 100],'Editable','off');
            app.Log.Value = "Listo. Carga tu CSV y pulsa Analizar.";
        end

        %% MÉTODOS PRINCIPALES
        function onCargar(app)
            [f,p] = uigetfile({'*.csv','Archivo CSV'},'Seleccionar ECG CSV');
            if isequal(f,0), return; end
            T = readtable(fullfile(p,f));
            app.raw = table2array(T(:,2)); % segunda columna
            app.log(sprintf('Archivo cargado: %s (N=%d)', f, numel(app.raw)));
        end

        function onAnalizar(app)
            if isempty(app.raw)
                app.log('⚠️ Primero carga un archivo CSV.');
                return;
            end

            % Parámetros
            app.fs = app.EdtFS.Value;
            app.duracion = app.EdtDur.Value;
            app.manualBeats = app.EdtManual.Value;

            % Recorte 
            n_muestras = app.fs * app.duracion;
            N = min(numel(app.raw), n_muestras);
            ecg_signal = app.raw(1:N);
            app.t = (0:N-1) / app.fs;

            % Filtrado
            [b, a] = butter(2, [0.5 40]/(app.fs/2), 'bandpass');
            app.filtered = filtfilt(b, a, ecg_signal);

            % Detección de picos R 
            [pks, locs] = findpeaks(app.filtered, app.t, ...
                'MinPeakHeight', 0.5 * max(app.filtered), ...
                'MinPeakDistance', 0.3);
            app.locs = locs;
            app.pks = pks;

            % DOMINIO DEL TIEMPO
            
            % Intervalos R-R
            rr_intervals_s = diff(app.locs);
            rr_intervals_ms = rr_intervals_s * 1000;
            app.rr_s = rr_intervals_s;
            app.rr_ms = rr_intervals_ms;


            % Calcular métricas 
            app.sdnn = std(rr_intervals_ms);
            app.rmssd = sqrt(mean(diff(rr_intervals_ms).^2));
            app.nn50 = sum(abs(diff(rr_intervals_ms)) > 50);
            app.pnn50 = (app.nn50 / (length(rr_intervals_ms) - 1)) * 100;

            %  DOMINIO DE FRECUENCIA 
            
            % Interpolación y resampling 
            app.fs_interp = 4;
            
            % Crear vector de tiempo acumulado
            t_rr = cumsum(rr_intervals_s);
            
            % Nuevo eje temporal uniforme
            t_interp = 0 : 1/app.fs_interp : t_rr(end);
            
            % Interpolación en MILISEGUNDOS con spline
            rr_interp = interp1(t_rr, rr_intervals_ms, t_interp, 'spline');
            
            % Eliminar NaN y centrar la señal
            rr_interp(isnan(rr_interp)) = [];
            rr_interp = rr_interp - mean(rr_interp);
            
            app.rr_interp = rr_interp;
            app.t_interp = t_interp(1:length(rr_interp));

            % Parámetros para Welch 
            window_size = 256;
            noverlap = 128;
            nfft = 512;
            if length(rr_interp) < window_size
                window_size = length(rr_interp);
                noverlap = floor(window_size/2);
                nfft = 2 * window_size;
            end

            % Cálculo de PSD 
            [psd, f] = pwelch(rr_interp, window_size, noverlap, nfft, app.fs_interp);
            app.psd = psd;
            app.f = f;

            % Bandas de frecuencia 
            lf_band = [0.04 0.15];
            hf_band = [0.15 0.4];

            % Índices de frecuencia
            lf_idx = (f >= lf_band(1)) & (f < lf_band(2));
            hf_idx = (f >= hf_band(1)) & (f < hf_band(2));

            % Cálculo de potencias 
            app.lf_power = trapz(f(lf_idx), psd(lf_idx));
            app.hf_power = trapz(f(hf_idx), psd(hf_idx));

            % Potencia total y relación LF/HF
            app.tp = app.lf_power + app.hf_power;
            if app.hf_power > 0
                app.lf_hf = app.lf_power / app.hf_power;
            else
                app.lf_hf = NaN;
            end

            % Potencia normalizada 
            app.lf_nu = (app.lf_power / (app.lf_power + app.hf_power)) * 100;
            app.hf_nu = (app.hf_power / (app.lf_power + app.hf_power)) * 100;

            % Dibujar resultados
            app.plotECG();
            app.plotTiempo();
            app.plotFrecuencia();
            app.plotWavelet();
            app.plotConfusion();

            % Log con resultados
            app.log(sprintf(['✅ Análisis completado.\n' ...
                '--- Parámetros de HRV en el Dominio del Tiempo ---\n' ...
                'SDNN (ms): %.2f | RMSSD (ms): %.2f | pNN50 (%%): %.2f\n' ...
                '--- Parámetros de HRV en el Dominio de la Frecuencia ---\n' ...
                'Potencia LF (ms²): %.2f | Potencia HF (ms²): %.2f\n' ...
                'Potencia Total (TP) (ms²): %.2f | Relación LF/HF: %.2f\n' ...
                'LF (n.u.): %.2f | HF (n.u.): %.2f'], ...
                app.sdnn, app.rmssd, app.pnn50, ...
                app.lf_power, app.hf_power, app.tp, app.lf_hf, ...
                app.lf_nu, app.hf_nu));
        end

        %% FUNCIONES DE GRAFICADO
        function plotECG(app)
            cla(app.AxECG);
            plot(app.AxECG, app.t, app.filtered, 'b'); 
            hold(app.AxECG,'on');
            plot(app.AxECG, app.locs, app.pks, 'ro','MarkerFaceColor','r');
            xlabel(app.AxECG,'Tiempo (s)'); 
            ylabel(app.AxECG,'Amplitud');
            title(app.AxECG,'Señal de ECG Filtrada con Picos R Detectados');
            legend(app.AxECG, 'Señal Filtrada', 'Picos R');
            grid(app.AxECG,'on');
            hold(app.AxECG,'off');
        end

        function plotTiempo(app)
            % Histograma 
            cla(app.AxHist);
            histogram(app.AxHist, app.rr_ms, 'BinWidth', 50);
            xlabel(app.AxHist,'Intervalo R-R (ms)'); 
            ylabel(app.AxHist,'Frecuencia'); 
            title(app.AxHist,'Histograma de Intervalos R-R');
            grid(app.AxHist,'on');

            % Poincaré 
            cla(app.AxPoincare);
            if length(app.rr_ms) > 1
                plot(app.AxPoincare, app.rr_ms(1:end-1), app.rr_ms(2:end), '.');
                axis(app.AxPoincare,'equal');
                xlabel(app.AxPoincare,'RR(n) (ms)'); 
                ylabel(app.AxPoincare,'RR(n+1) (ms)');
                title(app.AxPoincare,'Diagrama de Poincaré'); 
                grid(app.AxPoincare,'on');
            end
        end

        function plotFrecuencia(app)
            % PSD 
            cla(app.AxPSD);
            plot(app.AxPSD, app.f, 10*log10(app.psd), 'k', 'LineWidth', 1.5);
            hold(app.AxPSD, 'on');
            
            % Líneas de las bandas de frecuencia
            xline(app.AxPSD, 0.003, '--', 'ULF/VLF', 'Color', [0.6 0.6 0.6], 'LineWidth', 1.2, 'LabelVerticalAlignment', 'top');
            xline(app.AxPSD, 0.04, '--', 'VLF/LF', 'Color', [0.8 0.4 0], 'LineWidth', 1.5, 'LabelVerticalAlignment', 'top');
            xline(app.AxPSD, 0.15, '--', 'LF/HF', 'Color', [0 0.6 0], 'LineWidth', 1.5, 'LabelVerticalAlignment', 'top');
            xline(app.AxPSD, 0.4, '--', 'HF end', 'Color', [0 0.4 0.8], 'LineWidth', 1.5, 'LabelVerticalAlignment', 'top');
            
            % Frecuencia dominante
            [~, idx_max] = max(app.psd);
            f_dominante = app.f(idx_max);
            xline(app.AxPSD, f_dominante, '-r', sprintf('f_{dom} = %.3f Hz', f_dominante), ...
                'LineWidth', 2, 'LabelVerticalAlignment', 'bottom', 'LabelHorizontalAlignment', 'center');
            
            hold(app.AxPSD, 'off');
            
            title(app.AxPSD, 'Espectro de Potencia de los Intervalos R-R');
            xlabel(app.AxPSD, 'Frecuencia (Hz)'); 
            ylabel(app.AxPSD, 'Densidad de Potencia (dB/Hz)');
            xlim(app.AxPSD, [0 0.5]);
            grid(app.AxPSD, 'on');
            
            % Agregar leyenda con información de las bandas
            legend(app.AxPSD, {'PSD', 'ULF/VLF (0.003 Hz)', 'VLF/LF (0.04 Hz)', ...
                'LF/HF (0.15 Hz)', 'HF end (0.4 Hz)', 'Frecuencia Dominante'}, ...
                'Location', 'northeast', 'FontSize', 8);
        end

        function plotWavelet(app)
            cla(app.AxCWT);
            
            %% Transformada wavelet continua
            [wt, frq] = cwt(app.rr_interp, app.fs_interp);
            
            % Escalograma
            imagesc(app.AxCWT, app.t_interp, frq, abs(wt));
            axis(app.AxCWT, 'xy');
            set(app.AxCWT, 'YScale', 'log');
            
            xlabel(app.AxCWT, 'Tiempo (s)');
            ylabel(app.AxCWT, 'Frecuencia (Hz)');
            title(app.AxCWT, 'Transformada Wavelet Continua de HRV');
            colormap(app.AxCWT, 'parula');
            colorbar(app.AxCWT);
        end

        function plotConfusion(app)
            detected = numel(app.pks);
            manual = app.manualBeats;
            
            if manual == 0
                app.log('⚠️ Advertencia: No se especificó número de latidos reales.');
                TP = detected;
                FP = 0;
                FN = 0;
            else
                TP = min(detected, manual);
                FP = max(0, detected - manual);
                FN = max(0, manual - detected);
            end
            TN = 0;

            CM = [TP FP; FN TN];
            cla(app.AxCM);
            imagesc(app.AxCM, [1 0; 0 1]); 
            colormap(app.AxCM, [1 0 0; 0 0.6 0]); 
            caxis(app.AxCM, [0 1]);
            set(app.AxCM, 'XTick', 1:2, 'XTickLabel', {'Positivo','Negativo'},...
                'YTick', 1:2, 'YTickLabel', {'Positivo','Negativo'}, 'YDir', 'normal');
            xlabel(app.AxCM, 'VALORES REALES'); 
            ylabel(app.AxCM, 'VALORES PREDICCIÓN');
            title(app.AxCM, 'Matriz de Confusión (Detección de Latidos)');

            txt = {'Verdaderos Positivos','Falsos Positivos'; ...
                   'Falsos Negativos','Verdaderos Negativos'};
            vals = CM;
            for i = 1:2
                for j = 1:2
                    text(app.AxCM, j, i, sprintf('%s\n%d', txt{i,j}, vals(i,j)),...
                        'HorizontalAlignment', 'center', 'Color', 'w', ...
                        'FontWeight', 'bold', 'FontSize', 10);
                end
            end

            % Métricas
            precision = TP / max(TP + FP, eps);
            recall = TP / max(TP + FN, eps);
            F1 = 2 * precision * recall / max(precision + recall, eps);
            
            app.TblMetrics.Data = {
                'Detectados (findpeaks)', detected;
                'Reales (manual)', manual;
                'Precisión', sprintf('%.3f', precision);
                'Recall (Sensibilidad)', sprintf('%.3f', recall);
                'F1-score', sprintf('%.3f', F1);
            };
        end

        % UTILIDAD
        function log(app, msg)
            app.Log.Value = [app.Log.Value; string(msg)];
            drawnow;
        end
    end
end