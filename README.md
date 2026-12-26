# Biosignal Processing Portfolio (MATLAB & Arduino)

Colección de proyectos de **Procesamiento Digital de Bioseñales** (EMG, ECG y EEG) desarrollados en **MATLAB**, **Arduino** y **Web Dashboard**, orientados a la adquisición, filtrado, detección de eventos fisiológicos y análisis cuantitativo.

---

## Requisitos

- **MATLAB** (R2020b o superior recomendado) con **Signal Processing Toolbox** (y **Wavelet Toolbox** para análisis CWT/Wavelets).
- **Arduino IDE** (para los módulos embebidos `.ino`).

---

## Proyectos incluidos

### 1. Sistema de Monitoreo de Fatiga Muscular (EMG + Arduino + Web Dashboard)
- **Carpeta:** [`01-emg-fatigue-monitoring-system/`](01-emg-fatigue-monitoring-system/)
- **Componentes:**
  - `arduino/Adquisicion.ino` — Adquisición de señal electromiográfica (EMG) mediante Arduino.
  - `matlab/EMG_FatigueApp.m` — Aplicación completa en MATLAB para procesamiento de EMG y evaluación de fatiga muscular.
  - `matlab/emg_web_server.m` — Servidor web local en MATLAB para exponer métricas en tiempo real.
  - `emg_dashboard/index.html` y `data.json` — Dashboard web interactivo para visualizar la evolución de la fatiga.

---

### 2. Detector de Complejos QRS — Algoritmo Pan-Tompkins (GUI)
- **Carpeta:** [`02-qrs-pan-tompkins-detector/`](02-qrs-pan-tompkins-detector/)
- **Archivo:** `PanTompkinsQRSApp.m`
- **Descripción:** Implementación interactiva paso a paso del algoritmo Pan-Tompkins sobre señales ECG: filtro pasa-banda, derivada, elevación al cuadrado, ventana de integración móvil, umbrales adaptativos (`SPKI`/`NPKI`), cálculo de intervalos RR y evaluación con matriz de confusión.

---

### 3. Aplicación de Análisis de Variabilidad de la Frecuencia Cardíaca (HRV)
- **Carpeta:** [`03-hrv-analysis-app/`](03-hrv-analysis-app/)
- **Archivo:** `AnalisisHRVApp.m`
- **Descripción:** Interfaz gráfica con pestañas para análisis de HRV a partir de archivos CSV de ECG:
  - **Dominio del tiempo:** SDNN, RMSSD, NN50, pNN50, histograma RR y diagrama de Poincaré.
  - **Dominio de la frecuencia:** Densidad espectral de potencia (PSD), bandas LF/HF y razón LF/HF.
  - **Tiempo-Frecuencia:** Transformada Wavelet Continua (CWT).
  - **Validación:** Matriz de confusión y tabla de métricas.

---

### 4. Detección de Husos de Sueño (*Sleep Spindles*) en EEG
- **Carpeta:** [`04-eeg-sleep-spindles-detection/`](04-eeg-sleep-spindles-detection/)
- **Archivos:** `SleepSpindlesDetection.m` | `Automatic_detection_excerpt5.txt`
- **Descripción:** Procesamiento de señales EEG con filtrado pasa-banda Butterworth (0.5–40 Hz), estimación espectral por método de Welch, extracción de potencia por bandas (Delta, Theta, Alfa, Beta), detección de husos de sueño y evaluación mediante matriz de confusión contra anotaciones de referencia (*ground truth*).

---

### 5. Comparador Interactivo de Filtros Digitales en ECG (IIR, FIR y Wavelets)
- **Carpeta:** [`05-ecg-digital-filter-comparator/`](05-ecg-digital-filter-comparator/)
- **Archivos:** `ecg_filter_comparator.m` | `ecg_orig.txt` | `ecg_rdo.txt`
- **Descripción:** Herramienta gráfica para comparar el desempeño de filtros digitales **IIR Notch**, **FIR Notch** y **Wavelets** en la eliminación de ruido de señales ECG, incluyendo señales de prueba listas para cargar.

---

### 6. Filtro Digital en Tiempo Real en Arduino
- **Carpeta:** [`06-arduino-realtime-filter/`](06-arduino-realtime-filter/)
- **Archivo:** `Filtro_con_arduino.ino`
- **Descripción:** Implementación embebida de filtrado digital en tiempo real directamente sobre microcontrolador Arduino para acondicionamiento de bioseñales.

---

## Cómo ejecutar

1. Clona el repositorio:
   ```bash
   git clone https://github.com/<tu-usuario>/biosignal-processing-portfolio.git
   ```
2. Para los proyectos de MATLAB, abre la carpeta correspondiente y ejecuta el script o app desde la ventana de comandos (por ejemplo, `PanTompkinsQRSApp`, `AnalisisHRVApp` o `ecg_filter_comparator`).
3. Para los proyectos de Arduino, abre el archivo `.ino` en Arduino IDE y cárgalo en tu placa.
