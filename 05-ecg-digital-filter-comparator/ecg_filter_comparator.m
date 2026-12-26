function ecg_filter_comparator()
    % Interfaz para comparar filtros IIR, FIR y Wavelets en señal ECG
    
    % Crear figura principal
    fig = figure('Name', 'Comparación de Filtros ECG', ...
                 'Position', [50 50 1400 750], ...
                 'NumberTitle', 'off');
    
    % Panel de controles
    controlPanel = uipanel('Parent', fig, ...
                          'Title', 'Controles', ...
                          'Position', [0.02 0.55 0.22 0.43]);
    
    % Botón para cargar archivo
    uicontrol('Parent', controlPanel, ...
              'Style', 'pushbutton', ...
              'String', 'Cargar ECG (ecg_orig.txt)', ...
              'Units', 'normalized', ...
              'Position', [0.1 0.88 0.8 0.1], ...
              'Callback', @loadECG, ...
              'FontWeight', 'bold');
    
    % Selector de tipo de filtro
    uicontrol('Parent', controlPanel, ...
              'Style', 'text', ...
              'String', 'Tipo de Filtro:', ...
              'Units', 'normalized', ...
              'Position', [0.1 0.78 0.8 0.06], ...
              'HorizontalAlignment', 'left', ...
              'FontWeight', 'bold');
    
    filterType = uibuttongroup('Parent', controlPanel, ...
                               'Units', 'normalized', ...
                               'Position', [0.1 0.55 0.8 0.22], ...
                               'SelectionChangedFcn', @filterTypeChanged);
    
    uicontrol(filterType, 'Style', 'radiobutton', ...
              'String', 'IIR Notch', ...
              'Units', 'normalized', ...
              'Position', [0.1 0.7 0.8 0.25], ...
              'Tag', 'IIR');
    
    uicontrol(filterType, 'Style', 'radiobutton', ...
              'String', 'FIR Notch', ...
              'Units', 'normalized', ...
              'Position', [0.1 0.4 0.8 0.25], ...
              'Tag', 'FIR');
    
    uicontrol(filterType, 'Style', 'radiobutton', ...
              'String', 'Wavelets (Db4)', ...
              'Units', 'normalized', ...
              'Position', [0.1 0.1 0.8 0.25], ...
              'Tag', 'Wavelet');
    
    % Parámetros IIR/FIR
    paramPanel = uipanel('Parent', controlPanel, ...
                         'Title', 'Parámetros', ...
                         'Units', 'normalized', ...
                         'Position', [0.1 0.25 0.8 0.28]);
    
    uicontrol('Parent', paramPanel, ...
              'Style', 'text', ...
              'String', 'Ancho de banda (div):', ...
              'Units', 'normalized', ...
              'Position', [0.05 0.7 0.9 0.2], ...
              'HorizontalAlignment', 'left');
    
    bwSlider = uicontrol('Parent', paramPanel, ...
                         'Style', 'slider', ...
                         'Min', 10, 'Max', 100, 'Value', 35, ...
                         'Units', 'normalized', ...
                         'Position', [0.05 0.5 0.65 0.15]);
    
    bwText = uicontrol('Parent', paramPanel, ...
                       'Style', 'text', ...
                       'String', '35', ...
                       'Units', 'normalized', ...
                       'Position', [0.72 0.5 0.23 0.15]);
    
    uicontrol('Parent', paramPanel, ...
              'Style', 'text', ...
              'String', 'Orden FIR:', ...
              'Units', 'normalized', ...
              'Position', [0.05 0.25 0.9 0.15], ...
              'HorizontalAlignment', 'left');
    
    firOrderSlider = uicontrol('Parent', paramPanel, ...
                               'Style', 'slider', ...
                               'Min', 50, 'Max', 500, 'Value', 200, ...
                               'Units', 'normalized', ...
                               'Position', [0.05 0.05 0.65 0.15]);
    
    firOrderText = uicontrol('Parent', paramPanel, ...
                             'Style', 'text', ...
                             'String', '200', ...
                             'Units', 'normalized', ...
                             'Position', [0.72 0.05 0.23 0.15]);
    
    % Botones de acción
    uicontrol('Parent', controlPanel, ...
              'Style', 'pushbutton', ...
              'String', 'Aplicar Filtro', ...
              'Units', 'normalized', ...
              'Position', [0.1 0.13 0.8 0.09], ...
              'Callback', @applyFilter, ...
              'BackgroundColor', [0.2 0.8 0.2], ...
              'FontWeight', 'bold');
    
    uicontrol('Parent', controlPanel, ...
              'Style', 'pushbutton', ...
              'String', 'Comparar Todos', ...
              'Units', 'normalized', ...
              'Position', [0.1 0.02 0.8 0.09], ...
              'Callback', @compareAll, ...
              'BackgroundColor', [0.2 0.6 0.9], ...
              'FontWeight', 'bold');
    
    % Ejes para gráficas
    ax1 = axes('Parent', fig, 'Position', [0.28 0.72 0.34 0.24]);
    ax2 = axes('Parent', fig, 'Position', [0.65 0.72 0.34 0.24]);
    ax3 = axes('Parent', fig, 'Position', [0.28 0.40 0.34 0.24]);
    ax4 = axes('Parent', fig, 'Position', [0.65 0.40 0.34 0.24]);
    ax5 = axes('Parent', fig, 'Position', [0.05 0.05 0.45 0.22]);
    ax6 = axes('Parent', fig, 'Position', [0.54 0.05 0.45 0.22]);
    
    % Variables globales
    data = struct();
    data.ecg_noisy = [];
    data.ecg_filtered = [];
    data.Fs = 200;
    data.t = [];
    data.currentFilter = 'IIR';
    data.filters = struct();
    
    % Callbacks para sliders
    addlistener(bwSlider, 'Value', 'PostSet', @(~,~) set(bwText, 'String', sprintf('%.0f', get(bwSlider, 'Value'))));
    addlistener(firOrderSlider, 'Value', 'PostSet', @(~,~) set(firOrderText, 'String', sprintf('%.0f', get(firOrderSlider, 'Value'))));
    
    % Función para cambiar tipo de filtro
    function filterTypeChanged(~, event)
        data.currentFilter = event.NewValue.Tag;
    end
    
    % Función para cargar ECG
    function loadECG(~, ~)
        try
            data.ecg_noisy = load('ecg_rdo.txt');
            N = length(data.ecg_noisy);
            data.t = (0:N-1) / data.Fs;
            
            fprintf('\n========================================\n');
            fprintf('         SEÑAL ECG CARGADA\n');
            fprintf('========================================\n');
            fprintf('Puntos: %d\n', N);
            fprintf('Duración: %.2f segundos\n', data.t(end));
            fprintf('Fs: %d Hz\n', data.Fs);
            fprintf('========================================\n\n');
            
            % Graficar señal original
            cla(ax1);
            plot(ax1, data.t, data.ecg_noisy, 'b', 'LineWidth', 1);
            title(ax1, 'Señal ECG Ruidosa (Original)', 'FontWeight', 'bold');
            xlabel(ax1, 'Tiempo (s)');
            ylabel(ax1, 'Amplitud');
            grid(ax1, 'on');
            
            % Espectro original
            plotFFT(ax3, data.ecg_noisy, data.Fs, 'Espectro Original');
            
            msgbox('Señal cargada correctamente', 'Éxito');
        catch
            msgbox('Error al cargar ecg_orig.txt', 'Error');
        end
    end
    
    % Función para aplicar filtro
    function applyFilter(~, ~)
        if isempty(data.ecg_noisy)
            msgbox('Primero carga la señal ECG', 'Advertencia');
            return;
        end
        
        fprintf('\n========================================\n');
        fprintf('      APLICANDO FILTRO: %s\n', data.currentFilter);
        fprintf('========================================\n');
        
        switch data.currentFilter
            case 'IIR'
                applyIIR();
            case 'FIR'
                applyFIR();
            case 'Wavelet'
                applyWavelet();
        end
        
        % Graficar señal filtrada
        cla(ax2);
        plot(ax2, data.t, data.ecg_filtered, 'r', 'LineWidth', 1);
        title(ax2, sprintf('Señal Filtrada (%s)', data.currentFilter), 'FontWeight', 'bold');
        xlabel(ax2, 'Tiempo (s)');
        ylabel(ax2, 'Amplitud');
        grid(ax2, 'on');
        
        % Espectro filtrado
        plotFFT(ax4, data.ecg_filtered, data.Fs, 'Espectro Filtrado');
        
        % Respuesta en frecuencia
        if ~strcmp(data.currentFilter, 'Wavelet')
            plotFreqResponse(ax5, data.filters.(data.currentFilter).b, ...
                           data.filters.(data.currentFilter).a, data.Fs);
        else
            cla(ax5);
            text(ax5, 0.5, 0.5, 'Wavelets no tiene respuesta en frecuencia tradicional', ...
                 'HorizontalAlignment', 'center');
            axis(ax5, 'off');
        end
        
        % Métricas
        calculateMetrics();
    end
    
    % Filtro IIR Notch
    function applyIIR()
        bw_divisor = get(bwSlider, 'Value');
        wo = 50 / (data.Fs/2);
        bw = wo / bw_divisor;
        [b, a] = iirnotch(wo, bw);
        
        data.ecg_filtered = filtfilt(b, a, data.ecg_noisy);
        data.filters.IIR.b = b;
        data.filters.IIR.a = a;
        
        fprintf('Tipo: IIR Notch\n');
        fprintf('wo normalizado: %.4f\n', wo);
        fprintf('bw: %.6f\n', bw);
        fprintf('Divisor BW: %.0f\n', bw_divisor);
    end
    
    % Filtro FIR Notch
    function applyFIR()
        order = round(get(firOrderSlider, 'Value'));
        if mod(order, 2) == 1
            order = order + 1; % Asegurar orden par
        end
        
        % Diseño FIR con fir1 - banda de rechazo alrededor de 50 Hz
        f_notch = 50;
        bw_hz = 5; % Ancho de banda en Hz
        
        % Frecuencias normalizadas
        f_low = (f_notch - bw_hz/2) / (data.Fs/2);
        f_high = (f_notch + bw_hz/2) / (data.Fs/2);
        
        % Diseñar filtro notch FIR (pasabanda invertido)
        b = fir1(order, [f_low f_high], 'stop');
        a = 1;
        
        data.ecg_filtered = filtfilt(b, a, data.ecg_noisy);
        data.filters.FIR.b = b;
        data.filters.FIR.a = a;
        
        fprintf('Tipo: FIR Notch\n');
        fprintf('Orden: %d\n', order);
        fprintf('Frecuencia notch: %.1f Hz\n', f_notch);
        fprintf('Ancho de banda: %.1f Hz\n', bw_hz);
    end
    
    % Filtro Wavelet
    function applyWavelet()
        try
            % Verificar si existe Wavelet Toolbox
            if ~license('test', 'Wavelet_Toolbox')
                error('Wavelet Toolbox no disponible');
            end
            
            % Denoising con wavelets Db4
            level = 5;
            wname = 'db4';
            
            % Descomposición wavelet
            [C, L] = wavedec(data.ecg_noisy, level, wname);
            
            % Umbralizado suave (soft thresholding)
            sigma = median(abs(C)) / 0.6745;
            thr = sigma * sqrt(2 * log(length(data.ecg_noisy)));
            C_thr = wthresh(C, 's', thr);
            
            % Reconstrucción
            data.ecg_filtered = waverec(C_thr, L, wname);
            
            data.filters.Wavelet.wname = wname;
            data.filters.Wavelet.level = level;
            data.filters.Wavelet.thr = thr;
            
            fprintf('Tipo: Wavelet Denoising\n');
            fprintf('Wavelet: %s\n', wname);
            fprintf('Nivel: %d\n', level);
            fprintf('Umbral: %.4f\n', thr);
            
        catch ME
            msgbox('Wavelet Toolbox no disponible. Usa IIR o FIR.', 'Error');
            fprintf('Error: %s\n', ME.message);
            data.ecg_filtered = data.ecg_noisy;
        end
    end
    
    % Función para comparar todos los filtros
    function compareAll(~, ~)
        if isempty(data.ecg_noisy)
            msgbox('Primero carga la señal ECG', 'Advertencia');
            return;
        end
        
        fprintf('\n========================================\n');
        fprintf('    COMPARACIÓN DE TODOS LOS FILTROS\n');
        fprintf('========================================\n\n');
        
        % Aplicar cada filtro
        results = struct();
        
        % IIR
        data.currentFilter = 'IIR';
        applyIIR();
        results.IIR = data.ecg_filtered;
        metrics_IIR = getMetrics(results.IIR);
        
        % FIR
        data.currentFilter = 'FIR';
        applyFIR();
        results.FIR = data.ecg_filtered;
        metrics_FIR = getMetrics(results.FIR);
        
        % Wavelet
        data.currentFilter = 'Wavelet';
        applyWavelet();
        results.Wavelet = data.ecg_filtered;
        metrics_Wavelet = getMetrics(results.Wavelet);
        
        % Imprimir comparación
        fprintf('%-15s | %10s | %10s | %10s | %10s\n', 'Filtro', 'MSE', 'SNR (dB)', 'Red.50Hz', 'Pot.Señal');
        fprintf('---------------------------------------------------------------------\n');
        fprintf('%-15s | %10.4f | %10.2f | %9.1f%% | %10.2f\n', 'IIR', ...
                metrics_IIR.mse, metrics_IIR.snr, metrics_IIR.reduction_50Hz, metrics_IIR.power_signal);
        fprintf('%-15s | %10.4f | %10.2f | %9.1f%% | %10.2f\n', 'FIR', ...
                metrics_FIR.mse, metrics_FIR.snr, metrics_FIR.reduction_50Hz, metrics_FIR.power_signal);
        fprintf('%-15s | %10.4f | %10.2f | %9.1f%% | %10.2f\n', 'Wavelet', ...
                metrics_Wavelet.mse, metrics_Wavelet.snr, metrics_Wavelet.reduction_50Hz, metrics_Wavelet.power_signal);
        fprintf('========================================\n\n');
        
        % Crear figura comparativa
        figure('Name', 'Comparación de Filtros', 'Position', [100 100 1200 700]);
        
        % Señales en tiempo
        subplot(3,2,1);
        plot(data.t, results.IIR, 'r', 'LineWidth', 1);
        title('IIR Notch', 'FontWeight', 'bold');
        xlabel('Tiempo (s)'); ylabel('Amplitud');
        grid on;
        
        subplot(3,2,3);
        plot(data.t, results.FIR, 'g', 'LineWidth', 1);
        title('FIR Notch', 'FontWeight', 'bold');
        xlabel('Tiempo (s)'); ylabel('Amplitud');
        grid on;
        
        subplot(3,2,5);
        plot(data.t, results.Wavelet, 'b', 'LineWidth', 1);
        title('Wavelet Db4', 'FontWeight', 'bold');
        xlabel('Tiempo (s)'); ylabel('Amplitud');
        grid on;
        
        % Espectros
        subplot(3,2,2);
        plotFFT(gca, results.IIR, data.Fs, 'Espectro IIR');
        
        subplot(3,2,4);
        plotFFT(gca, results.FIR, data.Fs, 'Espectro FIR');
        
        subplot(3,2,6);
        plotFFT(gca, results.Wavelet, data.Fs, 'Espectro Wavelet');
    end
    
    % Función para graficar FFT
    function plotFFT(ax, signal, Fs, titleStr)
        N = length(signal);
        f = (0:N-1) * (Fs/N);
        Y = abs(fft(signal));
        
        plot(ax, f(1:floor(N/2)), Y(1:floor(N/2)), 'LineWidth', 1);
        title(ax, titleStr, 'FontWeight', 'bold');
        xlabel(ax, 'Frecuencia (Hz)');
        ylabel(ax, 'Magnitud');
        xlim(ax, [0 100]);
        grid(ax, 'on');
        hold(ax, 'on');
        xline(ax, 50, '--r', 'LineWidth', 1.5);
        hold(ax, 'off');
    end
    
    % Función para graficar respuesta en frecuencia
    function plotFreqResponse(ax, b, a, Fs)
        [H, W] = freqz(b, a, 2048, Fs);
        
        yyaxis(ax, 'left');
        plot(ax, W, 20*log10(abs(H)), 'b', 'LineWidth', 1.5);
        ylabel(ax, 'Magnitud (dB)');
        ylim(ax, [-80 5]);
        
        yyaxis(ax, 'right');
        plot(ax, W, unwrap(angle(H))*180/pi, 'r', 'LineWidth', 1);
        ylabel(ax, 'Fase (grados)');
        
        xlabel(ax, 'Frecuencia (Hz)');
        title(ax, 'Respuesta en Frecuencia del Filtro', 'FontWeight', 'bold');
        xlim(ax, [0 100]);
        grid(ax, 'on');
        hold(ax, 'on');
        xline(ax, 50, '--k', 'LineWidth', 1.5);
        hold(ax, 'off');
    end
    
    % Función para calcular métricas
    function calculateMetrics()
        metrics = getMetrics(data.ecg_filtered);
        
        fprintf('\n--- MÉTRICAS ---\n');
        fprintf('MSE: %.6f\n', metrics.mse);
        fprintf('SNR mejora: %.2f dB\n', metrics.snr);
        fprintf('Reducción 50 Hz: %.2f%%\n', metrics.reduction_50Hz);
        fprintf('Potencia señal: %.2f\n', metrics.power_signal);
        fprintf('Potencia ruido: %.2f\n', metrics.power_noise);
        fprintf('========================================\n\n');
    end
    
    % Función auxiliar para obtener métricas
    function metrics = getMetrics(filtered_signal)
        noise_removed = data.ecg_noisy - filtered_signal;
        
        metrics.mse = mean((data.ecg_noisy - filtered_signal).^2);
        metrics.power_signal = sum(filtered_signal.^2);
        metrics.power_noise = sum(noise_removed.^2);
        
        if metrics.power_noise > 0
            metrics.snr = 10 * log10(metrics.power_signal / metrics.power_noise);
        else
            metrics.snr = Inf;
        end
        
        % Reducción en 50 Hz
        N = length(data.ecg_noisy);
        f = (0:N-1) * (data.Fs/N);
        Y_orig = abs(fft(data.ecg_noisy));
        Y_filt = abs(fft(filtered_signal));
        
        [~, idx50] = min(abs(f - 50));
        if Y_orig(idx50) > 0
            metrics.reduction_50Hz = 100 * (1 - Y_filt(idx50) / Y_orig(idx50));
        else
            metrics.reduction_50Hz = 0;
        end
    end
end