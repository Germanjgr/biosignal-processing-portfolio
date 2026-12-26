%% === Sistema de Detección de Fatiga EMG v3.0 - Con GUI y Web Dashboard ===
% Versión mejorada con interfaz gráfica, análisis espectral avanzado y monitoreo web
% Hardware: Arduino + AD8832 EMG Sensor
% Autor: Sistema integrado 2025

clear; clc; close all;

%% ==================== INTERFAZ GRÁFICA DE CONFIGURACIÓN ====================
CONFIG = mostrar_gui_configuracion();

if isempty(CONFIG)
    fprintf('Configuración cancelada por el usuario.\n');
    return;
end

%% ==================== SELECCIÓN DE MODO ====================
if strcmp(CONFIG.modo, 'offline')
    fprintf('\n========================================\n');
    fprintf('   MODO: ANÁLISIS OFFLINE (DATASET)\n');
    fprintf('========================================\n');
    analizar_offline(CONFIG);
    
elseif strcmp(CONFIG.modo, 'realtime')
    fprintf('\n========================================\n');
    fprintf('   MODO: TIEMPO REAL (ARDUINO)\n');
    fprintf('========================================\n');
    analizar_realtime(CONFIG);
    
else
    error('Modo no válido. Usa "offline" o "realtime"');
end

%% ==================== FUNCIÓN: GUI CONFIGURACIÓN ====================
function CONFIG = mostrar_gui_configuracion()
    CONFIG = [];
    
    % Crear figura principal con estilo moderno (más alta para el checkbox web)
    fig = uifigure('Name', 'EMG Fatigue Detection System', ...
                   'Position', [100 50 900 800], ...
                   'Color', [0.15 0.15 0.18]);
    
    % ===== HEADER =====
    header = uipanel(fig, 'Position', [0 730 900 70], ...
                     'BackgroundColor', [0.12 0.12 0.15], ...
                     'BorderType', 'none');
    
    uilabel(header, 'Text', '⚡ EMG FATIGUE DETECTION', ...
            'Position', [30 25 400 35], ...
            'FontSize', 24, 'FontWeight', 'bold', ...
            'FontColor', [0.8 0.5 1]);
    
    uilabel(header, 'Text', 'v3.0 Professional', ...
            'Position', [30 5 200 20], ...
            'FontSize', 11, ...
            'FontColor', [0.5 0.5 0.6]);
    
    % Status indicator
    status_panel = uipanel(header, 'Position', [750 15 130 40], ...
                          'BackgroundColor', [0.2 0.25 0.3], ...
                          'BorderType', 'none');
    uilabel(status_panel, 'Text', '● READY', ...
            'Position', [15 10 100 20], ...
            'FontSize', 13, 'FontWeight', 'bold', ...
            'FontColor', [0.3 0.9 0.5]);
    
    % ===== MODO DE OPERACIÓN (Cards style) =====
    uilabel(fig, 'Text', '🎯 MODE SELECTION', ...
            'Position', [30 680 300 25], ...
            'FontSize', 14, 'FontWeight', 'bold', ...
            'FontColor', [0.9 0.9 0.95]);
    
    bg_modo = uibuttongroup(fig, 'Position', [30 590 840 80], ...
                           'BackgroundColor', [0.15 0.15 0.18], ...
                           'BorderType', 'none');
    
    % Card Offline
    card_offline = uipanel(bg_modo, 'Position', [10 10 400 60], ...
                          'BackgroundColor', [0.25 0.22 0.35], ...
                          'BorderType', 'line', 'BorderWidth', 2);
    rb_offline = uiradiobutton(bg_modo, 'Text', '', 'Position', [20 35 20 20]);
    rb_offline.Value = true;
    uilabel(card_offline, 'Text', '📊 OFFLINE ANALYSIS', ...
            'Position', [40 30 200 20], ...
            'FontSize', 13, 'FontWeight', 'bold', ...
            'FontColor', [0.9 0.9 1]);
    uilabel(card_offline, 'Text', 'Analyze historical EMG datasets', ...
            'Position', [40 10 250 15], ...
            'FontSize', 10, ...
            'FontColor', [0.7 0.7 0.8]);
    
    % Card Realtime
    card_realtime = uipanel(bg_modo, 'Position', [430 10 400 60], ...
                           'BackgroundColor', [0.22 0.28 0.35], ...
                           'BorderType', 'line', 'BorderWidth', 2);
    rb_realtime = uiradiobutton(bg_modo, 'Text', '', 'Position', [440 35 20 20]);
    uilabel(card_realtime, 'Text', '⚡ REAL-TIME MONITORING', ...
            'Position', [60 30 250 20], ...
            'FontSize', 13, 'FontWeight', 'bold', ...
            'FontColor', [0.9 0.9 1]);
    uilabel(card_realtime, 'Text', 'Live EMG monitoring with Arduino', ...
            'Position', [60 10 250 15], ...
            'FontSize', 10, ...
            'FontColor', [0.7 0.7 0.8]);
    
    % ===== PARÁMETROS GENERALES =====
    uilabel(fig, 'Text', '⚙️ GENERAL PARAMETERS', ...
            'Position', [30 545 300 25], ...
            'FontSize', 14, 'FontWeight', 'bold', ...
            'FontColor', [0.9 0.9 0.95]);
    
    pnl_general = uipanel(fig, 'Position', [30 430 840 110], ...
                         'BackgroundColor', [0.2 0.2 0.23], ...
                         'BorderType', 'none');
    
    % Grid layout para parámetros
    edt_fs = createParamField(pnl_general, 'Sampling Freq (Hz)', 200, [20 65]);
    edt_filt_low = createParamField(pnl_general, 'Low Pass (Hz)', 20, [230 65]);
    edt_filt_high = createParamField(pnl_general, 'High Pass (Hz)', 99, [440 65]);
    edt_umbral = createParamField(pnl_general, 'Fatigue Threshold (%)', -10, [650 65]);

    % ===== CONFIGURACIÓN OFFLINE =====
    uilabel(fig, 'Text', '📁 OFFLINE SETTINGS', ...
        'Position', [30 395 300 25], ...
        'FontSize', 14, 'FontWeight', 'bold', ...
        'FontColor', [0.9 0.9 0.95]);

    pnl_offline = uipanel(fig, 'Position', [30 240 840 150], ...
        'BackgroundColor', [0.2 0.2 0.23], ...
        'BorderType', 'none');

    % Archivo Dataset
    uilabel(pnl_offline, 'Text', 'Dataset File (.mat or .txt)', ...
        'Position', [20 115 150 20], ...
        'FontSize', 11, 'FontColor', [0.7 0.7 0.8]);
    edt_archivo = uieditfield(pnl_offline, 'text', ...
        'Position', [20 90 600 25], ...
        'Value', '', ...
        'BackgroundColor', [0.25 0.25 0.28], ...
        'FontColor', [0.9 0.9 0.95], ...
        'Editable', 'off');
    btn_browse = uibutton(pnl_offline, 'Text', '📂 Browse', ...
        'Position', [630 90 80 25], ...
        'BackgroundColor', [0.35 0.35 0.4], ...
        'FontColor', [0.9 0.9 0.95]);

    % Dropdown para Sujeto (inicialmente vacío)
    uilabel(pnl_offline, 'Text', 'Subject', ...
        'Position', [20 65 150 15], ...
        'FontSize', 10, 'FontColor', [0.7 0.7 0.8]);
    dd_sujeto = uidropdown(pnl_offline, ...
        'Items', {'(Select file first)'}, ...
        'Position', [20 40 180 22], ...
        'Value', '(Select file first)', ...
        'BackgroundColor', [0.25 0.25 0.28], ...
        'FontColor', [0.9 0.9 0.95], ...
        'Enable', 'off');

    % Canal y otros parámetros
    edt_canal = createParamField(pnl_offline, 'Channel', 5, [230 40]);

    dd_metodo = uidropdown(pnl_offline, ...
        'Items', {'Auto', 'Manual'}, ...
        'Position', [440 40 150 22], ...
        'Value', 'Auto', ...
        'BackgroundColor', [0.25 0.25 0.28], ...
        'FontColor', [0.9 0.9 0.95]);
    uilabel(pnl_offline, 'Text', 'Detection Method', ...
        'Position', [440 65 150 15], ...
        'FontSize', 10, 'FontColor', [0.7 0.7 0.8]);

    edt_dur_min = createParamField(pnl_offline, 'Min Duration (s)', 2, [20 0]);




    % ===== CONFIGURACIÓN TIEMPO REAL =====
    uilabel(fig, 'Text', '🔌 REAL-TIME SETTINGS', ...
            'Position', [30 195 300 25], ...
            'FontSize', 14, 'FontWeight', 'bold', ...
            'FontColor', [0.9 0.9 0.95]);
    
    pnl_realtime = uipanel(fig, 'Position', [30 80 840 110], ...
                          'BackgroundColor', [0.2 0.2 0.23], ...
                          'BorderType', 'none');
    
    edt_puerto = createParamField(pnl_realtime, 'Serial Port', 'COM5', [20 65], true);
    edt_baud = createParamField(pnl_realtime, 'Baudrate', 115200, [230 65]);
    edt_baseline = createParamField(pnl_realtime, 'Baseline (s)', 10, [440 65]);
    edt_ventana = createParamField(pnl_realtime, 'Window (s)', 2, [20 0]);
    edt_tiempo_max = createParamField(pnl_realtime, 'Max Time (s)', 120, [230 0]);

    % ===== DASHBOARD WEB =====
    chk_web = uicheckbox(pnl_realtime, ...
        'Text', '🌐 Enable Web Dashboard (Access from phone/browser)', ...
        'Position', [440 35 370 22], ...
        'Value', true, ...
        'FontColor', [0.9 0.9 0.95], ...
        'FontSize', 11);

    % ===== BOTONES DE ACCIÓN =====
    btn_iniciar = uibutton(fig, 'Text', '▶ START ANALYSIS', ...
                          'Position', [570 -10 280 50], ...    
                          'FontSize', 14, 'FontWeight', 'bold', ...
                          'BackgroundColor', [0.2 0.7 0.4], ...
                          'FontColor', [1 1 1], ...
                          'ButtonPushedFcn', @(~,~) uiresume(fig));
    
    btn_cancelar = uibutton(fig, 'Text', '✕ CANCEL', ...
                           'Position', [50 -10 150 50], ...    
                           'FontSize', 13, ...
                           'BackgroundColor', [0.7 0.2 0.2], ...
                           'FontColor', [1 1 1], ...
                           'ButtonPushedFcn', @(~,~) delete(fig));

    % Callback para browse
  btn_browse.ButtonPushedFcn = @(~,~) browse_archivo_mat(edt_archivo, dd_sujeto);
    
    % Esperar input
    uiwait(fig);
    
    % Verificar si la figura fue cerrada
    if ~isvalid(fig)
        return;
    end
    
    % Recopilar configuración
    CONFIG = struct();
    if rb_offline.Value
        CONFIG.modo = 'offline';
    else
        CONFIG.modo = 'realtime';
    end
    
    % Generales
    CONFIG.fs = edt_fs.Value;
    CONFIG.filtro_low = edt_filt_low.Value;
    CONFIG.filtro_high = edt_filt_high.Value;
    CONFIG.umbral_fatiga = edt_umbral.Value;
    CONFIG.umbral_activacion = 0.15;
    
    % Offline
    CONFIG.offline.archivo = edt_archivo.Value;
    CONFIG.offline.sujeto = dd_sujeto.Value;     
    CONFIG.offline.canal = edt_canal.Value;
    CONFIG.offline.metodo = lower(dd_metodo.Value);
    CONFIG.offline.duracion_minima = edt_dur_min.Value;

    
    % Realtime
    CONFIG.realtime.puerto = edt_puerto.Value;
    CONFIG.realtime.baudrate = edt_baud.Value;
    CONFIG.realtime.duracion_baseline = edt_baseline.Value;
    CONFIG.realtime.ventana_analisis = edt_ventana.Value;
    CONFIG.realtime.ventana_slide = 1;
    CONFIG.realtime.alertas_consecutivas = 3;
    CONFIG.realtime.tiempo_maximo = edt_tiempo_max.Value;
    
    % Verificar si chk_web existe y obtener su valor
    try
        CONFIG.realtime.web_enabled = chk_web.Value;
    catch
        CONFIG.realtime.web_enabled = false;
    end
    
    % Welch
    CONFIG.welch_ventana = 0.5;
    CONFIG.welch_overlap = 0.5;
    CONFIG.nfft = 1024;
    
    % Limpiar figura
    delete(fig);
end

function field = createParamField(parent, label, defaultValue, position, isText)
    if nargin < 5
        isText = false;
    end
    
    uilabel(parent, 'Text', label, ...
            'Position', [position(1) position(2)+25 180 15], ...
            'FontSize', 10, 'FontColor', [0.7 0.7 0.8]);
    
    if isText
        field = uieditfield(parent, 'text', ...
                           'Position', [position(1) position(2) 180 22], ...
                           'Value', defaultValue, ...
                           'BackgroundColor', [0.25 0.25 0.28], ...
                           'FontColor', [0.9 0.9 0.95]);
    else
        field = uieditfield(parent, 'numeric', ...
                           'Position', [position(1) position(2) 180 22], ...
                           'Value', defaultValue, ...
                           'BackgroundColor', [0.25 0.25 0.28], ...
                           'FontColor', [0.9 0.9 0.95]);
    end
end

function browse_archivo_mat(edt, dd_sujeto)
[file, path] = uigetfile({'*.mat;*.txt', 'Data Files (*.mat, *.txt)'; ...
    '*.mat', 'MAT Files (*.mat)'; ...
    '*.txt', 'Text Files (*.txt)'}, ...
    'Seleccionar archivo de datos EMG');
if file ~= 0
    fullpath = fullfile(path, file);
    edt.Value = fullpath;

    % Si es un archivo .mat, cargar y detectar sujetos
    [~, ~, ext] = fileparts(file);
    if strcmpi(ext, '.mat')
        try
            data = load(fullpath);

            % Detectar campos que empiezan con "Sub" o "sub"
            fields = fieldnames(data);
            sujetos = {};

            for i = 1:length(fields)
                if startsWith(fields{i}, 'Sub', 'IgnoreCase', true)
                    sujetos{end+1} = fields{i};
                end
            end

            if ~isempty(sujetos)
                dd_sujeto.Items = sujetos;
                dd_sujeto.Value = sujetos{1};
                dd_sujeto.Enable = 'on';
                fprintf('✓ Archivo MAT cargado: %d sujetos encontrados\n', length(sujetos));
            else
                dd_sujeto.Items = {'(No subjects found)'};
                dd_sujeto.Value = '(No subjects found)';
                dd_sujeto.Enable = 'off';
                warning('No se encontraron campos "Sub*" en el archivo .mat');
            end
        catch ME
            warning('Error al cargar archivo .mat: %s',  E.message);
            dd_sujeto.Items = {'(Error loading file)'};
            dd_sujeto.Value = '(Error loading file)';
            dd_sujeto.Enable = 'off';
        end
    else
        % Para archivos .txt, deshabilitar selector de sujeto
        dd_sujeto.Items = {'(N/A for .txt files)'};
        dd_sujeto.Value = '(N/A for .txt files)';
        dd_sujeto.Enable = 'off';
    end
end
end

%% ==================== FUNCIÓN: ANÁLISIS OFFLINE ====================
function analizar_offline(CONFIG)
    % Cargar datos
    fprintf('\n[CARGA] Archivo: %s\n', CONFIG.offline.archivo);
    
    [~, ~, ext] = fileparts(CONFIG.offline.archivo);
    
    if strcmpi(ext, '.mat')
        % Cargar archivo .mat y extraer sujeto seleccionado
        fprintf('        Sujeto: %s, Canal: %d\n', CONFIG.offline.sujeto, CONFIG.offline.canal);
        data_struct = load(CONFIG.offline.archivo);
        
        % Verificar que el sujeto existe
        if ~isfield(data_struct, CONFIG.offline.sujeto)
            error('El sujeto "%s" no existe en el archivo', CONFIG.offline.sujeto);
        end
        
        % Extraer datos del sujeto
        sujeto_data = data_struct.(CONFIG.offline.sujeto);
        
        % Verificar estructura
        if isstruct(sujeto_data) && isfield(sujeto_data, 'emg')
            % Caso: Sub(1).emg es una matriz
            data = sujeto_data.emg;
        elseif isnumeric(sujeto_data)
            % Caso: Sub es directamente la matriz
            data = sujeto_data;
        else
            error('Formato de datos no reconocido para el sujeto "%s"', CONFIG.offline.sujeto);
        end
        
        % Extraer canal específico
        if size(data, 2) >= CONFIG.offline.canal
            x = data(:, CONFIG.offline.canal);
        else
            error('El canal %d no existe. El dataset tiene %d canales', ...
                  CONFIG.offline.canal, size(data, 2));
        end
        
    else
        % Archivo .txt - carga tradicional
        fprintf('        Canal: %d\n', CONFIG.offline.canal);
        data = load(CONFIG.offline.archivo);
        
        if size(data, 2) >= CONFIG.offline.canal
            x = data(:, CONFIG.offline.canal);
        else
            error('El canal %d no existe. El dataset tiene %d canales', ...
                  CONFIG.offline.canal, size(data, 2));
        end
    end
    t = (0:numel(x)-1)' / CONFIG.fs;
    
    % Preprocesamiento
    [emg, env] = preprocesar_emg(x, CONFIG);
    
    % Selección de segmentos
    if strcmp(CONFIG.offline.metodo, 'auto')
        [idxB, idxF] = seleccionar_segmentos_auto(emg, env, t, CONFIG);
    else
        [idxB, idxF] = seleccionar_segmentos_manual(emg, env, t);
    end
    
    segB = emg(idxB);
    segF = emg(idxF);
    
    % Análisis espectral y métricas
    [MDF_B, MDF_F, MF_B, MF_F, PB, PF, f, deltaMDF, deltaMF] = ...
        calcular_metricas_fatiga(segB, segF, CONFIG);
    
    % Calcular espectrograma
    [S, F, T] = calcular_espectrograma(emg, CONFIG);
    
    % Tiempo de fatiga (inicio del segmento fatigado)
    tiempo_fatiga = t(idxF(1));
    
    % Reportar resultados
    reportar_resultados(MDF_B, MDF_F, MF_B, MF_F, deltaMDF, deltaMF, ...
        0, 0, CONFIG.offline.sujeto, CONFIG.offline.canal, CONFIG, false);
    
    % Visualización mejorada
    visualizar_offline(emg, env, t, idxB, idxF, PB, PF, f, MDF_B, MDF_F, ...
        deltaMDF, S, F, T, tiempo_fatiga, CONFIG.offline.sujeto, CONFIG);
end

%% ==================== FUNCIÓN: ANÁLISIS TIEMPO REAL ====================
function analizar_realtime(CONFIG)
    % Variable global para compartir datos con el servidor web
    global WEB_DATA;
    WEB_DATA = struct();
    WEB_DATA.emg_buffer = [];
    WEB_DATA.mdf_history = [];
    WEB_DATA.time_history = [];
    WEB_DATA.MDF_baseline = 0;
    WEB_DATA.current_mdf = 0;
    WEB_DATA.fatigue_detected = false;
    WEB_DATA.fatigue_time = -1;
    WEB_DATA.status = 'Initializing';
    
    % Iniciar servidor web si está habilitado
    web_server = [];
    if CONFIG.realtime.web_enabled
        try
            web_server = iniciar_servidor_web();
            fprintf('\n🌐 Web Dashboard disponible en:\n');
            fprintf('   http://localhost:8080\n');
            fprintf('   O desde tu teléfono: http://%s:8080\n', obtener_ip_local());
            fprintf('   (Asegúrate de estar en la misma red WiFi)\n\n');
        catch ME
            warning(E.identifier, '%s', E.message)
            CONFIG.realtime.web_enabled = false;
        end
    end
    
    % Configurar serial
    fprintf('\n[SERIAL] Conectando a %s @ %d baud...\n', ...
            CONFIG.realtime.puerto, CONFIG.realtime.baudrate);
    
    try
        s = serialport(CONFIG.realtime.puerto, CONFIG.realtime.baudrate);
        configureTerminator(s, "LF");
        flush(s);
        pause(2);
        fprintf('         Conexión establecida\n');
    catch
        error('No se pudo abrir puerto serial. Verifica puerto y Arduino conectado.');
    end
    
    % Preparar figura en tiempo real
    fig = figure('Name', 'Monitoreo Tiempo Real', 'Position', [50 50 1400 800]);
    preparar_visualizacion_realtime(fig);
    
    % === FASE 1: CAPTURA BASELINE ===
    fprintf('\n========================================\n');
    fprintf('FASE 1: CAPTURA BASELINE\n');
    fprintf('========================================\n');
    
    % ALERTA VISUAL ANTES DE COMENZAR
    fig_alerta = uifigure('Name', 'Preparación Baseline', ...
                         'Position', [400 300 500 300], ...
                         'Color', [0.15 0.15 0.18]);
    
    % Panel principal de alerta
    alerta_panel = uipanel(fig_alerta, 'Position', [20 20 460 260], ...
                          'BackgroundColor', [0.25 0.35 0.45], ...
                          'BorderType', 'line', 'BorderWidth', 3);
    
    % Ícono de advertencia
    uilabel(alerta_panel, 'Text', '⚠️', ...
            'Position', [180 190 100 50], ...
            'FontSize', 48);
    
    % Título
    uilabel(alerta_panel, 'Text', 'BASELINE CAPTURE', ...
            'Position', [50 155 360 30], ...
            'FontSize', 20, 'FontWeight', 'bold', ...
            'FontColor', [1 0.9 0.3], ...
            'HorizontalAlignment', 'center');
    
    % Instrucciones
    instrucciones = sprintf(['Ready to capture baseline reference\n\n' ...
                            '• Duration: %d seconds\n' ...
                            '• Perform LIGHT contraction\n' ...
                            '• Keep steady and consistent\n\n' ...
                            'Capture will start in 3 seconds...'], ...
                            CONFIG.realtime.duracion_baseline);
    
    uilabel(alerta_panel, 'Text', instrucciones, ...
            'Position', [30 30 400 120], ...
            'FontSize', 12, ...
            'FontColor', [0.9 0.9 0.95], ...
            'HorizontalAlignment', 'center');
    
    % Mostrar y esperar
    pause(3);
    delete(fig_alerta);
    
    fprintf('Realiza contracción LIGERA durante %d segundos...\n', CONFIG.realtime.duracion_baseline);
    fprintf('Captura iniciada...\n');
    
    N_baseline = CONFIG.fs * CONFIG.realtime.duracion_baseline;
    datos_baseline = capturar_datos_serial(s, N_baseline, CONFIG, 'BASELINE');
    
    if isempty(datos_baseline)
        delete(s);
        error('Error capturando baseline');
    end
    
    % Procesar baseline
    [emg_baseline, ~] = preprocesar_emg(datos_baseline, CONFIG);
    [MDF_baseline, ~, ~, ~, ~, ~, ~, ~, ~] = ...
        calcular_metricas_fatiga(emg_baseline, emg_baseline, CONFIG);
    
    % Actualizar datos web
    global WEB_DATA;
    WEB_DATA.MDF_baseline = MDF_baseline;
    WEB_DATA.status = 'Baseline Captured';
    
    fprintf('\n*** BASELINE CAPTURADO ***\n');
    fprintf('MDF Baseline: %.2f Hz\n', MDF_baseline);
    
    % === FASE 2: MONITOREO CONTINUO ===
    fprintf('\n========================================\n');
    fprintf('FASE 2: MONITOREO DE FATIGA\n');
    fprintf('========================================\n');
    fprintf('Comienza el ejercicio con la carga (6kg)\n');
    fprintf('Presiona Ctrl+C para detener\n');
    pause(3);
    
    % Inicializar variables de monitoreo
    N_ventana = CONFIG.fs * CONFIG.realtime.ventana_analisis;
    N_slide = CONFIG.fs * CONFIG.realtime.ventana_slide;
    buffer_datos = [];
    contador_alertas = 0;
    tiempo_inicio = tic;
    datos_historico = [];
    mdf_historico = [];
    tiempo_historico = [];
    estado_fatiga = false;
    tiempo_fatiga_detectada = -1;  % Guardar momento de detección
    
    % Reproducir sonido de inicio
    beep_inicio();
    
    try
        while toc(tiempo_inicio) < CONFIG.realtime.tiempo_maximo
            % Capturar nueva ventana
            nuevos_datos = capturar_datos_serial(s, N_slide, CONFIG, '');
            if isempty(nuevos_datos), continue; end
            
            % Agregar a buffer
            buffer_datos = [buffer_datos; nuevos_datos];
            datos_historico = [datos_historico; nuevos_datos];
            
            % Si tenemos suficientes datos, analizar
            if length(buffer_datos) >= N_ventana
                % Tomar última ventana
                ventana_actual = buffer_datos(end-N_ventana+1:end);
                
                % Preprocesar
                [emg_ventana, ~] = preprocesar_emg(ventana_actual, CONFIG);
                
                % Calcular MDF actual
                [MDF_actual, ~, ~, ~, ~, ~, ~, ~, ~] = ...
                    calcular_metricas_fatiga(emg_ventana, emg_ventana, CONFIG);
                
                % Calcular cambio
                cambio_mdf = 100 * (MDF_actual - MDF_baseline) / MDF_baseline;
                
                % Guardar histórico
                tiempo_actual = toc(tiempo_inicio);
                mdf_historico = [mdf_historico; MDF_actual];
                tiempo_historico = [tiempo_historico; tiempo_actual];
                
                % Actualizar datos web
                WEB_DATA.emg_buffer = datos_historico(max(1,end-CONFIG.fs*10+1):end); % Últimos 10s
                WEB_DATA.mdf_history = mdf_historico;
                WEB_DATA.time_history = tiempo_historico;
                WEB_DATA.current_mdf = MDF_actual;
                WEB_DATA.change_percent = cambio_mdf;
                
                % Detectar fatiga
                if cambio_mdf <= CONFIG.umbral_fatiga
                    contador_alertas = contador_alertas + 1;
                    fprintf('[%.1fs] ALERTA: MDF=%.1fHz (%.1f%%) [%d/%d]\n', ...
                           tiempo_actual, MDF_actual, cambio_mdf, ...
                           contador_alertas, CONFIG.realtime.alertas_consecutivas);
                    
                    if contador_alertas >= CONFIG.realtime.alertas_consecutivas && ~estado_fatiga
                        estado_fatiga = true;
                        tiempo_fatiga_detectada = tiempo_actual;  % Guardar momento exacto
                        fprintf('\n*** FATIGA CONFIRMADA EN t=%.1fs ***\n', tiempo_fatiga_detectada);
                        alerta_fatiga(s);
                        beep_fatiga();
                        % ACTUALIZAR WEB INMEDIATAMENTE
                        WEB_DATA.fatigue_detected = true;
                        WEB_DATA.fatigue_time = tiempo_fatiga_detectada;
                        WEB_DATA.status = sprintf('FATIGUE at %.1fs', tiempo_fatiga_detectada);
                    end
                else
                    contador_alertas = max(0, contador_alertas - 1);
                    fprintf('[%.1fs] OK: MDF=%.1fHz (%.1f%%)\n', ...
                           tiempo_actual, MDF_actual, cambio_mdf);
                end
                
                % Actualizar visualización
                actualizar_visualizacion_realtime(fig, datos_historico, ...
                    mdf_historico, tiempo_historico, MDF_baseline, ...
                    estado_fatiga, CONFIG);
                
                % Deslizar buffer
                buffer_datos = buffer_datos(N_slide+1:end);
            end
            
            drawnow;
        end
        
        fprintf('\nTiempo máximo alcanzado. Generando análisis final...\n');
        
    catch ME
        if ~strcmp(ME.identifier, 'MATLAB:interrupt')
            fprintf('\nError: %s\n', ME.message);
        else
            fprintf('\nInterrumpido por usuario. Generando análisis final...\n');
        end
    end
    
    % Cerrar conexión
    delete(s);
    fprintf('Conexión serial cerrada\n');
    
    % Detener servidor web si está activo
    if ~isempty(web_server)
        try
            stop(web_server);
            fprintf('Servidor web detenido\n');
        catch
        end
    end
    
    % === ANÁLISIS FINAL ===
    if ~isempty(datos_historico)
        generar_analisis_final_realtime(datos_historico, mdf_historico, tiempo_historico, ...
                                       MDF_baseline, estado_fatiga, tiempo_fatiga_detectada, CONFIG);
    end
    
    % Guardar datos
    guardar_sesion_realtime(datos_historico, mdf_historico, tiempo_historico, ...
                           MDF_baseline, estado_fatiga, tiempo_fatiga_detectada, CONFIG);
    
    % Mantener figuras abiertas - NO cerrar fig
    fprintf('\n✓ Análisis completado. Las gráficas permanecen abiertas.\n');
    fprintf('  Cierra las ventanas manualmente cuando termines.\n');
end

%% ==================== FUNCIONES AUXILIARES ====================

function [emg, env] = preprocesar_emg(x, CONFIG)
    x = x - mean(x);
    [b, a] = butter(4, [CONFIG.filtro_low CONFIG.filtro_high]/(CONFIG.fs/2), 'bandpass');
    emg = filtfilt(b, a, x);
    emg = emg / max(abs(emg));
    
    win_samples = round(0.2 * CONFIG.fs);
    env = sqrt(movmean(emg.^2, win_samples));
end

function [idxB, idxF] = seleccionar_segmentos_auto(emg, env, t, CONFIG)
    fprintf('\n[AUTO] Detectando segmentos...\n');
    
    activo = env > CONFIG.umbral_activacion;
    d_activo = diff([0; activo; 0]);
    inicios = find(d_activo == 1);
    finales = find(d_activo == -1) - 1;
    
    duraciones = (finales - inicios) / CONFIG.fs;
    bloques_validos = duraciones >= CONFIG.offline.duracion_minima;
    inicios = inicios(bloques_validos);
    finales = finales(bloques_validos);
    
    if length(inicios) < 2
        error('Pocos bloques. Usa modo manual o ajusta umbral_activacion');
    end
    
    idxB = inicios(1):finales(1);
    idxF = inicios(end):finales(end);
    
    fprintf('  -> Baseline: %.2f-%.2f s\n', t(idxB(1)), t(idxB(end)));
    fprintf('  -> Fatigado: %.2f-%.2f s\n', t(idxF(1)), t(idxF(end)));
end

function [idxB, idxF] = seleccionar_segmentos_manual(emg, env, t)
    fprintf('\n[MANUAL] Selección interactiva...\n');
    figure('Position', [100 100 1200 500]);
    subplot(2,1,1); plot(t, emg, 'k'); ylabel('EMG'); grid on;
    subplot(2,1,2); plot(t, env, 'r'); ylabel('RMS'); xlabel('Tiempo (s)'); grid on;
    title('2 clics BASELINE, 2 clics FATIGADO');
    
    [xb, ~] = ginput(2);
    [xf, ~] = ginput(2);
    
    idxB = find(t >= min(xb) & t <= max(xb));
    idxF = find(t >= min(xf) & t <= max(xf));
    close;
end

function [MDF_B, MDF_F, MF_B, MF_F, PB, PF, f, deltaMDF, deltaMF] = ...
         calcular_metricas_fatiga(segB, segF, CONFIG)
    
    wlen = round(CONFIG.welch_ventana * CONFIG.fs);
    ovlp = round(CONFIG.welch_overlap * wlen);
    
    [PB, f] = pwelch(segB, hamming(wlen), ovlp, CONFIG.nfft, CONFIG.fs);
    [PF, ~] = pwelch(segF, hamming(wlen), ovlp, CONFIG.nfft, CONFIG.fs);
    
    idx_freq = f >= 20 & f <= 150;
    f = f(idx_freq);
    PB = PB(idx_freq);
    PF = PF(idx_freq);
    
    % MDF
    cumPB = cumsum(PB) / sum(PB);
    cumPF = cumsum(PF) / sum(PF);
    MDF_B = f(find(cumPB >= 0.5, 1));
    MDF_F = f(find(cumPF >= 0.5, 1));
    
    % MF
    MF_B = sum(f .* PB) / sum(PB);
    MF_F = sum(f .* PF) / sum(PF);
    
    deltaMDF = 100 * (MDF_F - MDF_B) / MDF_B;
    deltaMF = 100 * (MF_F - MF_B) / MF_B;
end

function [S, F, T] = calcular_espectrograma(emg, CONFIG)
    % Espectrograma con ventana de 0.5s
    wlen = round(0.5 * CONFIG.fs);
    ovlp = round(0.75 * wlen);  % 75% overlap para mejor resolución
    
    [S, F, T] = spectrogram(emg, hamming(wlen), ovlp, CONFIG.nfft, CONFIG.fs, 'yaxis');
    
    % Filtrar frecuencias de interés (20-100 Hz)
    idx_freq = F >= 20 & F <= 100;
    S = S(idx_freq, :);
    F = F(idx_freq);
end

function datos = capturar_datos_serial(s, N_muestras, CONFIG, fase)
    datos = zeros(N_muestras, 1);
    periodo_ms = 1000 / CONFIG.fs;
    
    if ~isempty(fase)
        fprintf('Capturando %s: ', fase);
    end
    
    for i = 1:N_muestras
        tic_muestra = tic;
        
        try
            linea = readline(s);
            valor = str2double(linea);
            
            if ~isnan(valor)
                datos(i) = valor;
            end
        catch
        end
        
        if ~isempty(fase) && mod(i, floor(N_muestras/5)) == 0
            fprintf('%d%% ', round(100*i/N_muestras));
        end
        
        while toc(tic_muestra)*1000 < periodo_ms
        end
    end
    
    if ~isempty(fase)
        fprintf('OK\n');
    end
end

function alerta_fatiga(s)
    try
        writeline(s, 'F');
    catch
        warning('No se pudo enviar comando de alerta a Arduino');
    end
end

function beep_inicio()
    try
        sound(sin(2*pi*800*(0:0.0001:0.1)), 10000);
    catch
    end
end

function beep_fatiga()
    try
        for i = 1:3
            sound(sin(2*pi*1200*(0:0.0001:0.15)), 10000);
            pause(0.2);
        end
    catch
    end
end

function reportar_resultados(MDF_B, MDF_F, MF_B, MF_F, deltaMDF, deltaMF, IC_lower, IC_upper, sujeto, canal, CONFIG, usar_IC)
% CAMBIASTE: Agregaste "sujeto" como parámetro antes de "canal"
fprintf('\n========================================\n');
if ischar(sujeto) && ~contains(sujeto, '(N/A')
    fprintf('RESULTADOS - Sujeto: %s, Canal %d\n', sujeto, canal);
else
    fprintf('RESULTADOS - Canal %d\n', canal);
end
fprintf('========================================\n');
fprintf('MDF: %.2f → %.2f Hz (%.1f%%)\n', MDF_B, MDF_F, deltaMDF);
if usar_IC
    fprintf('IC 95%%: [%.1f%%, %.1f%%]\n', IC_lower, IC_upper);
end
fprintf('MF:  %.2f → %.2f Hz (%.1f%%)\n', MF_B, MF_F, deltaMF);

if deltaMDF <= CONFIG.umbral_fatiga
    fprintf('\n*** FATIGA DETECTADA ***\n');
else
    fprintf('\nNo hay fatiga significativa\n');
end
fprintf('========================================\n\n');
end

function preparar_visualizacion_realtime(fig)
    set(fig, 'Color', [0.15 0.15 0.18]);
    
    % Subplot 1: Señal EMG
    subplot(3,1,1);
    set(gca, 'Color', [0.2 0.2 0.23], 'XColor', [0.7 0.7 0.8], 'YColor', [0.7 0.7 0.8]);
    title('📊 EMG Signal (Last 10s)', 'Color', [0.9 0.9 0.95], 'FontSize', 12);
    ylabel('Amplitude', 'Color', [0.9 0.9 0.95]);
    grid on;
    set(gca, 'GridColor', [0.3 0.3 0.35], 'GridAlpha', 0.3);
    
    % Subplot 2: MDF Evolution
    subplot(3,1,2);
    set(gca, 'Color', [0.2 0.2 0.23], 'XColor', [0.7 0.7 0.8], 'YColor', [0.7 0.7 0.8]);
    title('📈 Median Frequency Evolution', 'Color', [0.9 0.9 0.95], 'FontSize', 12);
    ylabel('MDF (Hz)', 'Color', [0.9 0.9 0.95]);
    grid on;
    set(gca, 'GridColor', [0.3 0.3 0.35], 'GridAlpha', 0.3);
    
    % Subplot 3: Estado
    subplot(3,1,3);
    set(gca, 'Color', [0.2 0.2 0.23]);
    title('🔍 System Status', 'Color', [0.9 0.9 0.95], 'FontSize', 12);
    axis off;
end

function actualizar_visualizacion_realtime(fig, datos, mdf_hist, tiempo_hist, MDF_baseline, fatiga, CONFIG)
    figure(fig);
    set(fig, 'Color', [0.15 0.15 0.18]);
    
    % Señal EMG (últimos 10s)
    subplot(3,1,1);
    cla;
    ventana_vis = min(length(datos), CONFIG.fs * 10);
    t_vis = (0:ventana_vis-1) / CONFIG.fs;
    plot(t_vis, datos(end-ventana_vis+1:end), 'Color', [0.3 0.7 1], 'LineWidth', 1);
    set(gca, 'Color', [0.2 0.2 0.23], 'XColor', [0.7 0.7 0.8], 'YColor', [0.7 0.7 0.8]);
    ylabel('EMG', 'Color', [0.9 0.9 0.95]); 
    grid on;
    set(gca, 'GridColor', [0.3 0.3 0.35], 'GridAlpha', 0.3);
    
    % MDF histórico
    subplot(3,1,2);
    cla; hold on;
    
    % Área bajo la curva
    if ~isempty(mdf_hist)
        fill([tiempo_hist; flip(tiempo_hist)], ...
             [mdf_hist; ones(size(mdf_hist))*min(mdf_hist)], ...
             [0.2 0.5 0.8], 'FaceAlpha', 0.3, 'EdgeColor', 'none');
    end
    
    plot(tiempo_hist, mdf_hist, 'Color', [0.3 0.7 1], 'LineWidth', 2);
    yline(MDF_baseline, '--', 'Baseline', 'Color', [0.5 0.8 0.5], 'LineWidth', 1.5);
    yline(MDF_baseline * (1 + CONFIG.umbral_fatiga/100), '--', 'Threshold', ...
          'Color', [1 0.4 0.4], 'LineWidth', 1.5);
    
    set(gca, 'Color', [0.2 0.2 0.23], 'XColor', [0.7 0.7 0.8], 'YColor', [0.7 0.7 0.8]);
    ylabel('MDF (Hz)', 'Color', [0.9 0.9 0.95]); 
    xlabel('Time (s)', 'Color', [0.9 0.9 0.95]); 
    grid on;
    set(gca, 'GridColor', [0.3 0.3 0.35], 'GridAlpha', 0.3);
    
    % Estado
    subplot(3,1,3);
    cla; 
    set(gca, 'Color', [0.2 0.2 0.23]);
    axis off;
    
    if fatiga
        % Alerta de fatiga
        rectangle('Position', [0.1 0.3 0.8 0.4], ...
                 'FaceColor', [0.8 0.2 0.2], ...
                 'EdgeColor', [1 0.3 0.3], ...
                 'LineWidth', 3, 'Curvature', 0.2);
        text(0.5, 0.5, '⚠️ FATIGUE DETECTED', ...
             'HorizontalAlignment', 'center', 'VerticalAlignment', 'middle', ...
             'FontSize', 22, 'Color', [1 1 1], 'FontWeight', 'bold');
    else
        % Monitoreo activo
        rectangle('Position', [0.1 0.3 0.8 0.4], ...
                 'FaceColor', [0.2 0.6 0.3], ...
                 'EdgeColor', [0.3 0.8 0.4], ...
                 'LineWidth', 3, 'Curvature', 0.2);
        text(0.5, 0.5, '✓ MONITORING ACTIVE', ...
             'HorizontalAlignment', 'center', 'VerticalAlignment', 'middle', ...
             'FontSize', 22, 'Color', [1 1 1], 'FontWeight', 'bold');
    end
    
    drawnow;
end

function generar_analisis_final_realtime(datos, mdf_hist, tiempo_hist, MDF_baseline, fatiga, tiempo_fatiga, CONFIG)
    fprintf('\n========================================\n');
    fprintf('GENERANDO GRÁFICAS FINALES...\n');
    fprintf('========================================\n');
    
    % Preprocesar señal completa
    [emg, ~] = preprocesar_emg(datos, CONFIG);
    t = (0:length(datos)-1)' / CONFIG.fs;
    
    % Calcular espectrograma
    [S, F, T] = calcular_espectrograma(emg, CONFIG);
    
    % Calcular PSD promedio
    [P, f] = pwelch(emg, hamming(round(0.5*CONFIG.fs)), round(0.25*CONFIG.fs), CONFIG.nfft, CONFIG.fs);
    idx_freq = f >= 20 & f <= 100;
    f = f(idx_freq);
    P = P(idx_freq);
    
    % Crear figura de análisis final con estilo moderno
    fig_final = figure('Name', 'Final Analysis - Real-Time', ...
                      'Position', [50 50 1600 900], ...
                      'Color', [0.15 0.15 0.18]);
    
    % Subplot 1: Señal EMG completa con marca de fatiga
    subplot(2,2,1);
    plot(t, emg, 'Color', [0.3 0.7 1], 'LineWidth', 0.8); hold on;
    if tiempo_fatiga > 0
        xline(tiempo_fatiga, 'Color', [1 0.3 0.3], 'LineWidth', 2.5, ...
              'Label', sprintf('Fatigue: %.1fs', tiempo_fatiga), ...
              'LabelHorizontalAlignment', 'left', 'FontSize', 10, ...
              'LabelVerticalAlignment', 'top');
        % Marcar región de fatiga
        idx_fatiga = t >= tiempo_fatiga;
        plot(t(idx_fatiga), emg(idx_fatiga), 'Color', [1 0.4 0.4], 'LineWidth', 1);
    end
    set(gca, 'Color', [0.2 0.2 0.23], 'XColor', [0.7 0.7 0.8], 'YColor', [0.7 0.7 0.8]);
    xlabel('Time (s)', 'Color', [0.9 0.9 0.95]); 
    ylabel('EMG (normalized)', 'Color', [0.9 0.9 0.95]);
    title('📊 Complete EMG Signal', 'Color', [0.9 0.9 0.95], 'FontSize', 12);
    grid on;
    set(gca, 'GridColor', [0.3 0.3 0.35], 'GridAlpha', 0.3);
    xlim([0 max(t)]);
    legend('Normal', 'Fatigue Zone', 'Color', [0.25 0.25 0.28], 'TextColor', [0.9 0.9 0.95]);
    
    % Subplot 2: Evolución MDF con marca de fatiga
    subplot(2,2,2);
    hold on;
    
    % Área de fondo
    fill([tiempo_hist; flip(tiempo_hist)], ...
         [mdf_hist; ones(size(mdf_hist))*min(mdf_hist)*0.95], ...
         [0.2 0.5 0.8], 'FaceAlpha', 0.2, 'EdgeColor', 'none');
    
    plot(tiempo_hist, mdf_hist, 'Color', [0.3 0.7 1], 'LineWidth', 2.5);
    yline(MDF_baseline, '--', sprintf('Baseline: %.1f Hz', MDF_baseline), ...
          'Color', [0.5 0.8 0.5], 'LineWidth', 2, 'LabelHorizontalAlignment', 'left');
    yline(MDF_baseline * (1 + CONFIG.umbral_fatiga/100), '--', 'Threshold', ...
          'Color', [1 0.4 0.4], 'LineWidth', 2, 'LabelHorizontalAlignment', 'right');
    
    if tiempo_fatiga > 0
        xline(tiempo_fatiga, 'Color', [1 0.3 0.3], 'LineWidth', 2.5);
        plot(tiempo_fatiga, interp1(tiempo_hist, mdf_hist, tiempo_fatiga), ...
             'o', 'MarkerSize', 14, 'LineWidth', 3, ...
             'MarkerFaceColor', [1 0.3 0.3], 'MarkerEdgeColor', [1 1 1]);
    end
    
    set(gca, 'Color', [0.2 0.2 0.23], 'XColor', [0.7 0.7 0.8], 'YColor', [0.7 0.7 0.8]);
    xlabel('Time (s)', 'Color', [0.9 0.9 0.95]); 
    ylabel('MDF (Hz)', 'Color', [0.9 0.9 0.95]);
    title('📈 Median Frequency Evolution', 'Color', [0.9 0.9 0.95], 'FontSize', 12);
    grid on;
    set(gca, 'GridColor', [0.3 0.3 0.35], 'GridAlpha', 0.3);
    xlim([0 max(tiempo_hist)]);
    
    % Subplot 3: Densidad Espectral de Potencia
    subplot(2,2,3);
    area(f, 10*log10(P/max(P)), 'FaceColor', [0.3 0.7 1], 'FaceAlpha', 0.4, 'EdgeColor', [0.3 0.7 1], 'LineWidth', 2);
    set(gca, 'Color', [0.2 0.2 0.23], 'XColor', [0.7 0.7 0.8], 'YColor', [0.7 0.7 0.8]);
    xlabel('Frequency (Hz)', 'Color', [0.9 0.9 0.95]); 
    ylabel('PSD (dB)', 'Color', [0.9 0.9 0.95]);
    title('🎵 Power Spectral Density', 'Color', [0.9 0.9 0.95], 'FontSize', 12);
    grid on;
    set(gca, 'GridColor', [0.3 0.3 0.35], 'GridAlpha', 0.3);
    xlim([20 100]);
    ylim([-40 0]);
    
    % Subplot 4: Espectrograma con marca de fatiga
    subplot(2,2,4);
    imagesc(T, F, 10*log10(abs(S)));
    axis xy;
    colormap(gca, 'turbo');
    c = colorbar;
    c.Label.String = 'Power (dB)';
    c.Color = [0.9 0.9 0.95];
    c.Box = 'off';
    
    set(gca, 'Color', [0.2 0.2 0.23], 'XColor', [0.7 0.7 0.8], 'YColor', [0.7 0.7 0.8]);
    xlabel('Time (s)', 'Color', [0.9 0.9 0.95]); 
    ylabel('Frequency (Hz)', 'Color', [0.9 0.9 0.95]);
    title('🌈 Time-Frequency Spectrogram', 'Color', [0.9 0.9 0.95], 'FontSize', 12);
    ylim([20 100]);
    
    if tiempo_fatiga > 0
        hold on;
        xline(tiempo_fatiga, 'Color', [1 1 1], 'LineWidth', 2.5, ...
              'Label', 'Fatigue', 'LabelHorizontalAlignment', 'left', ...
              'LabelVerticalAlignment', 'bottom');
    end
    
    % Título general
    if fatiga
        sgtitle(sprintf('⚠️ FINAL ANALYSIS - FATIGUE DETECTED at t=%.1fs | Baseline MDF: %.1f Hz', ...
                tiempo_fatiga, MDF_baseline), ...
                'FontSize', 16, 'FontWeight', 'bold', 'Color', [1 0.4 0.4]);
    else
        sgtitle(sprintf('✓ FINAL ANALYSIS - No Fatigue Detected | Baseline MDF: %.1f Hz', ...
                MDF_baseline), ...
                'FontSize', 16, 'FontWeight', 'bold', 'Color', [0.5 0.9 0.5]);
    end
    
    fprintf('Gráficas finales generadas exitosamente.\n');
end

function visualizar_offline(emg, env, t, idxB, idxF, PB, PF, f, MDF_B, MDF_F, deltaMDF, S, F, T, tiempo_fatiga, sujeto, CONFIG)
    % Crear figura principal con estilo moderno
    figure('Color', [0.15 0.15 0.18], 'Position', [50 50 1600 900]);
    
    % Determinar si hay fatiga
    criterio = deltaMDF <= CONFIG.umbral_fatiga;
    
    if criterio
        resultado_texto = 'FATIGUE DETECTED';
        resultado_color = [0.8 0.2 0.2];
        status_emoji = '⚠️';
    else
        resultado_texto = 'No Significant Fatigue';
        resultado_color = [0.2 0.6 0.3];
        status_emoji = '✓';
    end
    
    % Subplot 1: Señal EMG con segmentos y marca temporal
    subplot(3,2,1);
    plot(t, emg, 'Color', [0.4 0.4 0.5], 'LineWidth', 0.5); hold on;
    plot(t(idxB), emg(idxB), 'Color', [0.3 0.7 1], 'LineWidth', 2);
    plot(t(idxF), emg(idxF), 'Color', [1 0.4 0.4], 'LineWidth', 2);
    xline(tiempo_fatiga, 'Color', [1 0.3 0.3], 'LineWidth', 2, ...
          'Label', sprintf('Fatigue: %.1fs', tiempo_fatiga), ...
          'LabelHorizontalAlignment', 'left', 'LabelVerticalAlignment', 'top');
    
    set(gca, 'Color', [0.2 0.2 0.23], 'XColor', [0.7 0.7 0.8], 'YColor', [0.7 0.7 0.8]);
    legend('Complete Signal', 'Baseline', 'Fatigued', 'Location', 'best', ...
           'Color', [0.25 0.25 0.28], 'TextColor', [0.9 0.9 0.95]);
    ylabel('EMG (normalized)', 'Color', [0.9 0.9 0.95]); 
    xlabel('Time (s)', 'Color', [0.9 0.9 0.95]);
    grid on;
    set(gca, 'GridColor', [0.3 0.3 0.35], 'GridAlpha', 0.3);
    title('📊 EMG Signal - Selected Segments', 'Color', [0.9 0.9 0.95], 'FontSize', 11);
    
    % Subplot 2: Envelope RMS
    subplot(3,2,2);
    plot(t, env, 'Color', [0.4 0.4 0.5], 'LineWidth', 0.5); hold on;
    plot(t(idxB), env(idxB), 'Color', [0.3 0.7 1], 'LineWidth', 2.5);
    plot(t(idxF), env(idxF), 'Color', [1 0.4 0.4], 'LineWidth', 2.5);
    xline(tiempo_fatiga, 'Color', [1 0.3 0.3], 'LineWidth', 2);
    
    set(gca, 'Color', [0.2 0.2 0.23], 'XColor', [0.7 0.7 0.8], 'YColor', [0.7 0.7 0.8]);
    ylabel('RMS Envelope', 'Color', [0.9 0.9 0.95]); 
    xlabel('Time (s)', 'Color', [0.9 0.9 0.95]); 
    grid on;
    set(gca, 'GridColor', [0.3 0.3 0.35], 'GridAlpha', 0.3);
    title('📉 RMS Envelope', 'Color', [0.9 0.9 0.95], 'FontSize', 11);
    legend('Complete', 'Baseline', 'Fatigued', 'Location', 'best', ...
           'Color', [0.25 0.25 0.28], 'TextColor', [0.9 0.9 0.95]);
    
    % Subplot 3: PSD normalizado con área
    subplot(3,2,3);
    area(f, PB/max(PB), 'FaceColor', [0.3 0.7 1], 'FaceAlpha', 0.3, 'EdgeColor', [0.3 0.7 1], 'LineWidth', 2); 
    hold on;
    area(f, PF/max(PF), 'FaceColor', [1 0.4 0.4], 'FaceAlpha', 0.3, 'EdgeColor', [1 0.4 0.4], 'LineWidth', 2);
    xline(MDF_B, '--', sprintf('MDF_B=%.1fHz', MDF_B), 'Color', [0.3 0.7 1], 'LineWidth', 2, 'LabelHorizontalAlignment', 'left');
    xline(MDF_F, '--', sprintf('MDF_F=%.1fHz', MDF_F), 'Color', [1 0.4 0.4], 'LineWidth', 2, 'LabelHorizontalAlignment', 'right');
    
    set(gca, 'Color', [0.2 0.2 0.23], 'XColor', [0.7 0.7 0.8], 'YColor', [0.7 0.7 0.8]);
    legend('Baseline', 'Fatigued', 'Location', 'best', ...
           'Color', [0.25 0.25 0.28], 'TextColor', [0.9 0.9 0.95]);
    ylabel('PSD (normalized)', 'Color', [0.9 0.9 0.95]); 
    xlabel('Frequency (Hz)', 'Color', [0.9 0.9 0.95]); 
    grid on;
    set(gca, 'GridColor', [0.3 0.3 0.35], 'GridAlpha', 0.3);
    title(sprintf('🎵 Spectral Density - MDF Change: %.1f%%', deltaMDF), 'Color', [0.9 0.9 0.95], 'FontSize', 11);
    xlim([20 100]);
    
    % Subplot 4: PSD en dB
    subplot(3,2,4);
    plot(f, 10*log10(PB/max(PB)), 'Color', [0.3 0.7 1], 'LineWidth', 2.5); hold on;
    plot(f, 10*log10(PF/max(PF)), 'Color', [1 0.4 0.4], 'LineWidth', 2.5);
    
    set(gca, 'Color', [0.2 0.2 0.23], 'XColor', [0.7 0.7 0.8], 'YColor', [0.7 0.7 0.8]);
    ylabel('PSD (dB)', 'Color', [0.9 0.9 0.95]); 
    xlabel('Frequency (Hz)', 'Color', [0.9 0.9 0.95]); 
    grid on;
    set(gca, 'GridColor', [0.3 0.3 0.35], 'GridAlpha', 0.3);
    ylim([-40 0]);
    xlim([20 100]);
    title('📊 Spectral Density (dB scale)', 'Color', [0.9 0.9 0.95], 'FontSize', 11);
    legend('Baseline', 'Fatigued', 'Location', 'best', ...
           'Color', [0.25 0.25 0.28], 'TextColor', [0.9 0.9 0.95]);
    
    % Subplot 5: Espectrograma con marca temporal
    subplot(3,2,5);
    imagesc(T, F, 10*log10(abs(S)));
    axis xy;
    colormap(gca, 'turbo');
    c = colorbar;
    c.Label.String = 'Power (dB)';
    c.Color = [0.9 0.9 0.95];
    c.Box = 'off';
    
    set(gca, 'Color', [0.2 0.2 0.23], 'XColor', [0.7 0.7 0.8], 'YColor', [0.7 0.7 0.8]);
    xlabel('Time (s)', 'Color', [0.9 0.9 0.95]); 
    ylabel('Frequency (Hz)', 'Color', [0.9 0.9 0.95]);
    title('🌈 Time-Frequency Spectrogram', 'Color', [0.9 0.9 0.95], 'FontSize', 11);
    ylim([20 100]);
    hold on;
    xline(tiempo_fatiga, 'Color', [1 1 1], 'LineWidth', 2.5, ...
          'Label', 'Fatigue Start', 'LabelHorizontalAlignment', 'left', ...
          'LabelVerticalAlignment', 'bottom');
    
    % Subplot 6: RESULTADO FINAL con diseño moderno
    subplot(3,2,6); 
    axis off;
    set(gca, 'Color', [0.2 0.2 0.23]);
    
    % Cuadro grande de resultado con gradiente simulado
    rectangle('Position', [0.05 0.4 0.9 0.35], ...
              'FaceColor', resultado_color, ...
              'EdgeColor', [1 1 1], ...
              'LineWidth', 3, 'Curvature', 0.15);
    
    text(0.5, 0.575, sprintf('%s %s', status_emoji, resultado_texto), ...
         'HorizontalAlignment', 'center', 'VerticalAlignment', 'middle', ...
         'FontSize', 22, 'FontWeight', 'bold', 'Color', [1 1 1]);
    
    % Panel de métricas con diseño card
    rectangle('Position', [0.1 0.05 0.8 0.3], ...
              'FaceColor', [0.25 0.25 0.28], ...
              'EdgeColor', [0.4 0.4 0.45], ...
              'LineWidth', 2, 'Curvature', 0.1);
    
    metricas_str = sprintf(['MDF: %.1f → %.1f Hz (%.1f%%)\n' ...
                           'Fatigue Time: %.1f s\n' ...
                           'Threshold: ≤%.0f%% drop\n' ...
                           'Status: %s'], ...
                           MDF_B, MDF_F, deltaMDF, tiempo_fatiga, ...
                           CONFIG.umbral_fatiga, ...
                           ternary(criterio, 'Detected ✓', 'Not Detected'));
    
    text(0.5, 0.2, metricas_str, 'HorizontalAlignment', 'center', ...
         'FontSize', 12, 'FontWeight', 'normal', 'Color', [0.9 0.9 0.95]);
    
    % Título general
    if ischar(sujeto) && ~contains(sujeto, '(N/A')
        titulo = sprintf('⚡ EMG Fatigue Analysis - %s, Channel %d | Method: %s', ...
                        sujeto, CONFIG.offline.canal, upper(CONFIG.offline.metodo));
    else
        titulo = sprintf('⚡ EMG Fatigue Analysis - Channel %d | Method: %s', ...
                        CONFIG.offline.canal, upper(CONFIG.offline.metodo));
    end
    
    sgtitle(titulo, 'FontSize', 16, 'FontWeight', 'bold', 'Color', [0.9 0.9 0.95]);
    
    fprintf('\n✓ Análisis completado. Las gráficas permanecen abiertas.\n');
    fprintf('  Cierra las ventanas manualmente cuando termines.\n');
end

function result = ternary(condition, true_val, false_val)
    if condition
        result = true_val;
    else
        result = false_val;
    end
end

function guardar_sesion_realtime(datos, mdf_hist, tiempo_hist, MDF_baseline, fatiga, tiempo_fatiga, CONFIG)
    resultados = struct();
    resultados.datos_raw = datos;
    resultados.mdf_historico = mdf_hist;
    resultados.tiempo = tiempo_hist;
    resultados.MDF_baseline = MDF_baseline;
    resultados.fatiga_detectada = fatiga;
    resultados.tiempo_fatiga = tiempo_fatiga;
    resultados.config = CONFIG;
    resultados.fecha = datestr(now);
    
    nombre = sprintf('sesion_emg_%s.mat', datestr(now, 'yyyymmdd_HHMMSS'));
    save(nombre, 'resultados');
    fprintf('\nSesión guardada: %s\n', nombre);
end

%% ==================== FUNCIONES SERVIDOR WEB ====================

function server = iniciar_servidor_web()
    % Crear directorio temporal para archivos web
    web_dir = fullfile(tempdir, 'emg_dashboard');
    if ~exist(web_dir, 'dir')
        mkdir(web_dir);
    end
    
    % Crear archivo HTML del dashboard
    crear_dashboard_html(web_dir);
    
    % Iniciar servidor HTTP simple
    server = crear_servidor_http(web_dir);
end

function crear_dashboard_html(web_dir)
    html_file = fullfile(web_dir, 'index.html');
    
    html_content = ['<!DOCTYPE html>' char(10) ...
'<html lang="en">' char(10) ...
'<head>' char(10) ...
'    <meta charset="UTF-8">' char(10) ...
'    <meta name="viewport" content="width=device-width, initial-scale=1.0">' char(10) ...
'    <title>EMG Fatigue Monitor</title>' char(10) ...
'    <script src="https://cdn.jsdelivr.net/npm/chart.js@3.9.1/dist/chart.min.js"></script>' char(10) ...
'    <style>' char(10) ...
'        * { margin: 0; padding: 0; box-sizing: border-box; }' char(10) ...
'        body {' char(10) ...
'            font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, sans-serif;' char(10) ...
'            background: linear-gradient(135deg, #1a1a2e 0%, #16213e 100%);' char(10) ...
'            color: #e6e6f2;' char(10) ...
'            min-height: 100vh;' char(10) ...
'            padding: 15px;' char(10) ...
'        }' char(10) ...
'        .container { max-width: 1200px; margin: 0 auto; }' char(10) ...
'        .header {' char(10) ...
'            background: rgba(255,255,255,0.05);' char(10) ...
'            padding: 20px;' char(10) ...
'            border-radius: 15px;' char(10) ...
'            margin-bottom: 20px;' char(10) ...
'            backdrop-filter: blur(10px);' char(10) ...
'        }' char(10) ...
'        .header h1 {' char(10) ...
'            font-size: 24px;' char(10) ...
'            background: linear-gradient(90deg, #4db3ff, #b84dff);' char(10) ...
'            -webkit-background-clip: text;' char(10) ...
'            -webkit-text-fill-color: transparent;' char(10) ...
'        }' char(10) ...
'        .status-card {' char(10) ...
'            background: rgba(255,255,255,0.08);' char(10) ...
'            padding: 20px;' char(10) ...
'            border-radius: 15px;' char(10) ...
'            margin-bottom: 15px;' char(10) ...
'            backdrop-filter: blur(10px);' char(10) ...
'            border: 1px solid rgba(255,255,255,0.1);' char(10) ...
'        }' char(10) ...
'        .metric-grid {' char(10) ...
'            display: grid;' char(10) ...
'            grid-template-columns: repeat(auto-fit, minmax(150px, 1fr));' char(10) ...
'            gap: 15px;' char(10) ...
'            margin-bottom: 20px;' char(10) ...
'        }' char(10) ...
'        .metric-box {' char(10) ...
'            background: linear-gradient(135deg, rgba(77,179,255,0.2), rgba(184,77,255,0.2));' char(10) ...
'            padding: 15px;' char(10) ...
'            border-radius: 12px;' char(10) ...
'            text-align: center;' char(10) ...
'            border: 1px solid rgba(255,255,255,0.15);' char(10) ...
'        }' char(10) ...
'        .metric-label { font-size: 12px; opacity: 0.7; margin-bottom: 5px; }' char(10) ...
'        .metric-value { font-size: 28px; font-weight: bold; }' char(10) ...
'        .metric-unit { font-size: 14px; opacity: 0.8; margin-left: 5px; }' char(10) ...
'        .chart-container {' char(10) ...
'            background: rgba(255,255,255,0.05);' char(10) ...
'            padding: 20px;' char(10) ...
'            border-radius: 15px;' char(10) ...
'            margin-bottom: 15px;' char(10) ...
'            height: 300px;' char(10) ...
'        }' char(10) ...
'        .alert {' char(10) ...
'            background: linear-gradient(135deg, #ff4444, #cc0000);' char(10) ...
'            padding: 20px;' char(10) ...
'            border-radius: 15px;' char(10) ...
'            text-align: center;' char(10) ...
'            font-size: 22px;' char(10) ...
'            font-weight: bold;' char(10) ...
'            animation: pulse 1.5s infinite;' char(10) ...
'            display: none;' char(10) ...
'        }' char(10) ...
'        @keyframes pulse {' char(10) ...
'            0%, 100% { opacity: 1; transform: scale(1); }' char(10) ...
'            50% { opacity: 0.8; transform: scale(1.02); }' char(10) ...
'        }' char(10) ...
'        .status-badge {' char(10) ...
'            display: inline-block;' char(10) ...
'            padding: 8px 15px;' char(10) ...
'            border-radius: 20px;' char(10) ...
'            font-size: 14px;' char(10) ...
'            font-weight: bold;' char(10) ...
'        }' char(10) ...
'        .status-ok { background: #2ecc71; color: white; }' char(10) ...
'        .status-warning { background: #f39c12; color: white; }' char(10) ...
'        .status-danger { background: #e74c3c; color: white; }' char(10) ...
'    </style>' char(10) ...
'</head>' char(10) ...
'<body>' char(10) ...
'    <div class="container">' char(10) ...
'        <div class="header">' char(10) ...
'            <h1>⚡ EMG Fatigue Monitor</h1>' char(10) ...
'            <p id="updateTime">Loading...</p>' char(10) ...
'        </div>' char(10) ...
'        ' char(10) ...
'        <div class="alert" id="fatigueAlert">⚠️ FATIGUE DETECTED!</div>' char(10) ...
'        ' char(10) ...
'        <div class="status-card">' char(10) ...
'            <h3>System Status: <span id="statusBadge" class="status-badge">Initializing</span></h3>' char(10) ...
'        </div>' char(10) ...
'        ' char(10) ...
'        <div class="metric-grid">' char(10) ...
'            <div class="metric-box">' char(10) ...
'                <div class="metric-label">Baseline MDF</div>' char(10) ...
'                <div class="metric-value" id="baseline">--<span class="metric-unit">Hz</span></div>' char(10) ...
'            </div>' char(10) ...
'            <div class="metric-box">' char(10) ...
'                <div class="metric-label">Current MDF</div>' char(10) ...
'                <div class="metric-value" id="currentMDF">--<span class="metric-unit">Hz</span></div>' char(10) ...
'            </div>' char(10) ...
'            <div class="metric-box">' char(10) ...
'                <div class="metric-label">Change</div>' char(10) ...
'                <div class="metric-value" id="change">--<span class="metric-unit">%</span></div>' char(10) ...
'            </div>' char(10) ...
'        </div>' char(10) ...
'        ' char(10) ...
'        <div class="chart-container">' char(10) ...
'            <canvas id="mdfChart"></canvas>' char(10) ...
'        </div>' char(10) ...
'        ' char(10) ...
'        <div class="chart-container">' char(10) ...
'            <canvas id="emgChart"></canvas>' char(10) ...
'        </div>' char(10) ...
'    </div>' char(10) ...
'    ' char(10) ...
'    <script>' char(10) ...
'        const mdfCtx = document.getElementById("mdfChart").getContext("2d");' char(10) ...
'        const emgCtx = document.getElementById("emgChart").getContext("2d");' char(10) ...
'        ' char(10) ...
'        const mdfChart = new Chart(mdfCtx, {' char(10) ...
'            type: "line",' char(10) ...
'            data: {' char(10) ...
'                labels: [],' char(10) ...
'                datasets: [{' char(10) ...
'                    label: "MDF (Hz)",' char(10) ...
'                    data: [],' char(10) ...
'                    borderColor: "#4db3ff",' char(10) ...
'                    backgroundColor: "rgba(77, 179, 255, 0.2)",' char(10) ...
'                    tension: 0.4,' char(10) ...
'                    fill: true' char(10) ...
'                }]' char(10) ...
'            },' char(10) ...
'            options: {' char(10) ...
'                responsive: true,' char(10) ...
'                maintainAspectRatio: false,' char(10) ...
'                plugins: { legend: { labels: { color: "#e6e6f2" } } },' char(10) ...
'                scales: {' char(10) ...
'                    y: { ticks: { color: "#e6e6f2" }, grid: { color: "rgba(255,255,255,0.1)" } },' char(10) ...
'                    x: { ticks: { color: "#e6e6f2" }, grid: { color: "rgba(255,255,255,0.1)" } }' char(10) ...
'                }' char(10) ...
'            }' char(10) ...
'        });' char(10) ...
'        ' char(10) ...
'        const emgChart = new Chart(emgCtx, {' char(10) ...
'            type: "line",' char(10) ...
'            data: {' char(10) ...
'                labels: [],' char(10) ...
'                datasets: [{' char(10) ...
'                    label: "EMG Signal",' char(10) ...
'                    data: [],' char(10) ...
'                    borderColor: "#b84dff",' char(10) ...
'                    borderWidth: 1,' char(10) ...
'                    pointRadius: 0' char(10) ...
'                }]' char(10) ...
'            },' char(10) ...
'            options: {' char(10) ...
'                responsive: true,' char(10) ...
'                maintainAspectRatio: false,' char(10) ...
'                plugins: { legend: { labels: { color: "#e6e6f2" } } },' char(10) ...
'                scales: {' char(10) ...
'                    y: { ticks: { color: "#e6e6f2" }, grid: { color: "rgba(255,255,255,0.1)" } },' char(10) ...
'                    x: { ticks: { color: "#e6e6f2" }, grid: { color: "rgba(255,255,255,0.1)" } }' char(10) ...
'                }' char(10) ...
'            }' char(10) ...
'        });' char(10) ...
'        ' char(10) ...
'        function updateData() {' char(10) ...
'            fetch("/data")' char(10) ...
'                .then(res => res.json())' char(10) ...
'                .then(data => {' char(10) ...
'                    document.getElementById("baseline").innerHTML = data.baseline.toFixed(1) + ''<span class="metric-unit">Hz</span>'';' char(10) ...
'                    document.getElementById("currentMDF").innerHTML = data.current.toFixed(1) + ''<span class="metric-unit">Hz</span>'';' char(10) ...
'                    document.getElementById("change").innerHTML = data.change.toFixed(1) + ''<span class="metric-unit">%</span>'';' char(10) ...
'                    ' char(10) ...
'                    const badge = document.getElementById("statusBadge");' char(10) ...
'                    badge.textContent = data.status;' char(10) ...
'                    badge.className = "status-badge " + (data.fatigue ? "status-danger" : "status-ok");' char(10) ...
'                    ' char(10) ...
'                    document.getElementById("fatigueAlert").style.display = data.fatigue ? "block" : "none";' char(10) ...
'                    ' char(10) ...
'                    mdfChart.data.labels = data.time;' char(10) ...
'                    mdfChart.data.datasets[0].data = data.mdf;' char(10) ...
'                    mdfChart.update("none");' char(10) ...
'                    ' char(10) ...
'                    const emgLabels = Array.from({length: data.emg.length}, (_, i) => i);' char(10) ...
'                    emgChart.data.labels = emgLabels;' char(10) ...
'                    emgChart.data.datasets[0].data = data.emg;' char(10) ...
'                    emgChart.update("none");' char(10) ...
'                    ' char(10) ...
'                    document.getElementById("updateTime").textContent = "Last update: " + new Date().toLocaleTimeString();' char(10) ...
'                })' char(10) ...
'                .catch(err => console.error("Error:", err));' char(10) ...
'        }' char(10) ...
'        ' char(10) ...
'        setInterval(updateData, 1000);' char(10) ...
'        updateData();' char(10) ...
'    </script>' char(10) ...
'</body>' char(10) ...
'</html>'];
    
    fid = fopen(html_file, 'w');
    fprintf(fid, '%s', html_content);
    fclose(fid);
end

function server = crear_servidor_http(web_dir)
    % Esta es una versión simplificada usando tcpip
    % En MATLAB R2021b+ puedes usar matlab.net.http.Server
    
    % Iniciar servidor en puerto 8080
    server = struct();
    server.port = 8080;
    server.active = true;
    
    % Crear timer para servir requests
    server.timer = timer('Period', 0.1, 'ExecutionMode', 'fixedRate', ...
                        'TimerFcn', @(~,~) procesar_requests(web_dir));
    start(server.timer);
end

function procesar_requests(web_dir)
    % Esta función se ejecutaría continuamente para servir requests
    % Implementación simplificada - en producción usarías websockets o SSE
    global WEB_DATA;
    
    % Guardar datos en archivo JSON para que el cliente lo lea
    json_file = fullfile(web_dir, 'data.json');
    
    if ~isempty(WEB_DATA) && isfield(WEB_DATA, 'MDF_baseline')
        data_struct = struct();
        data_struct.baseline = WEB_DATA.MDF_baseline;
        data_struct.current = WEB_DATA.current_mdf;
        data_struct.change = WEB_DATA.change_percent;
        data_struct.status = WEB_DATA.status;
        data_struct.fatigue = WEB_DATA.fatigue_detected;
        data_struct.time = WEB_DATA.time_history;
        data_struct.mdf = WEB_DATA.mdf_history;
        data_struct.emg = WEB_DATA.emg_buffer;
        
        % Escribir JSON
        json_str = jsonencode(data_struct);
        fid = fopen(json_file, 'w');
        fprintf(fid, '%s', json_str);
        fclose(fid);
    end
end

function ip = obtener_ip_local()
    % Obtener IP local de la máquina
    try
        [~, result] = system('ipconfig');
        tokens = regexp(result, 'IPv4[^\n]*:\s*(\d+\.\d+\.\d+\.\d+)', 'tokens');
        if ~isempty(tokens)
            ip = tokens{1}{1};
        else
            ip = 'localhost';
        end
    catch
        ip = 'localhost';
    end
end