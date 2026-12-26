/*
 * Sistema de Captura EMG para Análisis de Fatiga
 * Hardware: Arduino Nano/Uno + AD8832 EMG Sensor
 * 
 * FUNCIÓN: Captura señal EMG a 200Hz usando Timer1 (interrupciones)
 * MATLAB hace todo el procesamiento y análisis
 * 
 * PROTOCOLO SERIAL:
 * - Arduino → MATLAB: Envía valor analógico (0-1023) cada 5ms (200Hz)
 * - MATLAB → Arduino: 'F' para activar alerta de fatiga
 * 
 * CONEXIONES:
 * - AD8832 OUT → A0 (señal EMG)
 * - LED Verde  → Pin 13 (estado OK)
 * - LED Rojo   → Pin 12 (alerta fatiga)
 * - Buzzer     → Pin 11 (alerta sonora)
 * 
 * VENTAJA INTERRUPCIONES:
 * - Muestreo exacto a 200.00 Hz (sin drift temporal)
 * - No depende del loop() principal
 * - Mayor precisión espectral en análisis FFT
 */

// ==================== CONFIGURACIÓN ====================
// Pines
const int EMG_PIN = A0;           // Entrada analógica EMG
const int LED_OK = 13;            // LED verde (estado normal)
const int LED_FATIGA = 12;        // LED rojo (fatiga detectada)
const int BUZZER_PIN = 11;        // Buzzer alerta

// Parámetros de muestreo
const int SAMPLE_RATE = 200;      // Hz - frecuencia de muestreo

// Variables globales de muestreo (accedidas por ISR)
volatile int valor_emg = 0;       // Valor leído del ADC
volatile bool nueva_muestra = false; // Flag para indicar muestra lista

// Variables de estado
bool fatiga_detectada = false;
bool alerta_activa = false;
unsigned long tiempo_alerta = 0;
const unsigned long DURACION_ALERTA = 2000; // ms - duración buzzer/led

// ==================== SETUP ====================
void setup() {
  // Configurar pines
  pinMode(EMG_PIN, INPUT);
  pinMode(LED_OK, OUTPUT);
  pinMode(LED_FATIGA, OUTPUT);
  pinMode(BUZZER_PIN, OUTPUT);
  
  // Inicializar serial
  Serial.begin(115200);
  
  // Estado inicial: LED verde encendido
  digitalWrite(LED_OK, HIGH);
  digitalWrite(LED_FATIGA, LOW);
  digitalWrite(BUZZER_PIN, LOW);
  
  // Esperar conexión MATLAB
  while (!Serial) {
    ; // Esperar puerto serial
  }
  
  // Señal de inicialización
  parpadear_ok();
  
  // Configurar Timer1 para interrupciones a 200Hz
  configurar_timer1();
  
  delay(100);
}

// ==================== CONFIGURACIÓN TIMER1 ====================
void configurar_timer1() {
  /*
   * Timer1 en modo CTC (Clear Timer on Compare Match)
   * Frecuencia Arduino: 16 MHz
   * Prescaler: 64
   * Frecuencia del timer: 16MHz / 64 = 250 kHz
   * Para 200 Hz: 250000 / 200 = 1250 ciclos
   * OCR1A = 1250 - 1 = 1249
   */
  
  noInterrupts();  // Deshabilitar interrupciones globales
  
  // Configurar Timer1
  TCCR1A = 0;      // Modo normal (no PWM)
  TCCR1B = 0;      // Reset
  TCNT1 = 0;       // Contador a 0
  
  // Configurar comparación (CTC mode)
  OCR1A = 1249;    // Valor de comparación para 200Hz
                   // (16MHz / 64 prescaler) / 200Hz - 1
  
  // Modo CTC (Clear Timer on Compare)
  TCCR1B |= (1 << WGM12);
  
  // Prescaler = 64 (CS11 y CS10)
  TCCR1B |= (1 << CS11) | (1 << CS10);
  
  // Habilitar interrupción por comparación
  TIMSK1 |= (1 << OCIE1A);
  
  interrupts();    // Habilitar interrupciones globales
}

// ==================== ISR - RUTINA DE INTERRUPCIÓN ====================
ISR(TIMER1_COMPA_vect) {
  /*
   * Esta función se ejecuta EXACTAMENTE cada 5ms (200Hz)
   * IMPORTANTE: Mantener código mínimo aquí para no perder muestras
   */
  
  // Leer ADC (toma ~100μs)
  valor_emg = analogRead(EMG_PIN);
  
  // Marcar que hay nueva muestra disponible
  nueva_muestra = true;
}

// ==================== LOOP PRINCIPAL ====================
void loop() {
  // Enviar muestra si está disponible
  if (nueva_muestra) {
    nueva_muestra = false;  // Reset flag
    
    // Enviar a MATLAB vía serial
    Serial.println(valor_emg);
    
    // Parpadeo suave LED OK (cada 1s = cada 200 muestras)
    static uint16_t contador_muestras = 0;
    if (!fatiga_detectada) {
      contador_muestras++;
      if (contador_muestras >= 200) {  // 200 muestras = 1 segundo
        digitalWrite(LED_OK, !digitalRead(LED_OK));
        contador_muestras = 0;
      }
    }
  }
  
  // Procesar comandos de MATLAB (no bloqueante)
  if (Serial.available() > 0) {
    char comando = Serial.read();
    
    if (comando == 'F' || comando == 'f') {
      // Comando de FATIGA detectada
      activar_alerta_fatiga();
    }
    else if (comando == 'R' || comando == 'r') {
      // Reset (volver a estado normal)
      reset_sistema();
    }
  }
  
  // Gestionar alerta activa
  if (alerta_activa) {
    gestionar_alerta();
  }
}

// ==================== FUNCIONES AUXILIARES ====================

void activar_alerta_fatiga() {
  if (!fatiga_detectada) {
    fatiga_detectada = true;
    alerta_activa = true;
    tiempo_alerta = millis();
    
    // Activar LED rojo y apagar verde
    digitalWrite(LED_OK, LOW);
    digitalWrite(LED_FATIGA, HIGH);
    
    // Patrón de alerta sonora (3 beeps cortos)
    for (int i = 0; i < 3; i++) {
      tone(BUZZER_PIN, 1200, 150);  // 1200Hz por 150ms
      delay(200);
    }
    
    // Mantener alerta visual
    digitalWrite(LED_FATIGA, HIGH);
  }
}

void gestionar_alerta() {
  // Parpadeo LED rojo durante alerta
  unsigned long tiempo_transcurrido = millis() - tiempo_alerta;
  
  if (tiempo_transcurrido < DURACION_ALERTA) {
    // Parpadear LED rojo rápido (5Hz)
    if ((millis() / 100) % 2 == 0) {
      digitalWrite(LED_FATIGA, HIGH);
    } else {
      digitalWrite(LED_FATIGA, LOW);
    }
  } else {
    // Después de la alerta, mantener LED rojo fijo
    digitalWrite(LED_FATIGA, HIGH);
    alerta_activa = false;
  }
}

void reset_sistema() {
  // Volver a estado inicial
  fatiga_detectada = false;
  alerta_activa = false;
  
  digitalWrite(LED_OK, HIGH);
  digitalWrite(LED_FATIGA, LOW);
  digitalWrite(BUZZER_PIN, LOW);
  
  // Beep de confirmación
  tone(BUZZER_PIN, 800, 100);
}

void parpadear_ok() {
  // Secuencia de inicio: 3 parpadeos rápidos
  for (int i = 0; i < 3; i++) {
    digitalWrite(LED_OK, HIGH);
    delay(100);
    digitalWrite(LED_OK, LOW);
    delay(100);
  }
  digitalWrite(LED_OK, HIGH);
}

// ==================== NOTAS TÉCNICAS ====================
/*
 * PRECISIÓN DEL MUESTREO CON TIMER1:
 * 
 * Frecuencia real = 16,000,000 Hz / (64 × 1250) = 200.00 Hz exactos
 * Periodo = 5.000 ms (sin drift acumulativo)
 * 
 * vs loop() con delay/delayMicroseconds:
 * - loop(): ~200 ± 5 Hz (depende de código en loop)
 * - Timer1: 200.000 Hz (independiente del loop)
 * 
 * VENTAJAS PARA ANÁLISIS ESPECTRAL:
 * 
 * 1. Sin jitter temporal → FFT más preciso
 * 2. Nyquist real a 100Hz → No aliasing hasta 100Hz
 * 3. Bins de frecuencia exactos → MDF más confiable
 * 
 * CONSIDERACIONES:
 * 
 * - La ISR se ejecuta cada 5ms EXACTOS
 * - analogRead() toma ~100μs (2% del periodo)
 * - Serial.println() en loop() no bloquea muestreo
 * - Si Serial buffer se llena, muestras se pierden (avisar en MATLAB)
 * 
 * CALIBRACIÓN DEL SENSOR AD8832:
 * 
 * 1. Ganancia: Ajustar potenciómetro para rango 0-5V
 * 2. Offset: Centrar señal en ~2.5V en reposo
 * 3. Verificar en Serial Monitor que valores oscilan 200-800
 * 
 * DIAGRAMA DE CONEXIÓN:
 * 
 *   AD8832 EMG Sensor        Arduino Nano/Uno
 *   ==================       ================
 *   VCC -------------------- 5V
 *   GND -------------------- GND
 *   OUT -------------------- A0
 *   
 *   LED Verde (+) ---------- Pin 13 (con resistencia 220Ω)
 *   LED Verde (-) ---------- GND
 *   
 *   LED Rojo (+) ----------- Pin 12 (con resistencia 220Ω)
 *   LED Rojo (-) ----------- GND
 *   
 *   Buzzer (+) ------------- Pin 11
 *   Buzzer (-) ------------- GND
 * 
 * VERIFICACIÓN DEL TIMING:
 * 
 * Para verificar que muestrea exactamente a 200Hz:
 * 1. Conectar generador de funciones a A0: 50Hz senoidal
 * 2. Capturar 1000 muestras en MATLAB (5 segundos)
 * 3. Calcular FFT: pico debe estar en exactamente 50Hz
 * 4. Si pico está desviado → revisar cálculo OCR1A
 * 
 * CÁLCULO DE OCR1A PARA OTRAS FRECUENCIAS:
 * 
 * OCR1A = (F_CPU / (PRESCALER × F_SAMPLE)) - 1
 * 
 * Ejemplos:
 * - 100 Hz: OCR1A = (16000000 / (64 × 100)) - 1 = 2499
 * - 200 Hz: OCR1A = (16000000 / (64 × 200)) - 1 = 1249 ✓
 * - 500 Hz: OCR1A = (16000000 / (64 × 500)) - 1 = 499
 * - 1000Hz: OCR1A = (16000000 / (64 × 1000)) - 1 = 249
 * 
 * LIMITACIONES:
 * 
 * - Frecuencia máxima con prescaler 64: ~3.9 kHz
 * - Para frecuencias mayores, reducir prescaler
 * - Serial @ 115200 baud transmite ~11520 bytes/s
 * - A 200Hz enviamos 200 valores/s (~1200 bytes/s con "\n")
 * - Margen seguro: 10× bajo límite serial
 * 
 * PROTOCOLO DE COMUNICACIÓN:
 * 
 * Arduino → MATLAB:
 *   Formato: "valor\n" (ASCII, un entero 0-1023 por línea)
 *   Ejemplo: "512\n518\n503\n..."
 * 
 * MATLAB → Arduino:
 *   'F' o 'f': Activar alerta fatiga
 *   'R' o 'r': Reset sistema
 * 
 * TIPS DE DEPURACIÓN:
 * 
 * 1. Serial Monitor debe mostrar ~200 valores por segundo
 * 2. Valores deben oscilar suavemente (no saltos erráticos)
 * 3. LED verde parpadea cada 1 segundo exacto
 * 4. Al contraer músculo, valores deben aumentar amplitud
 * 5. Si valores saturan (0 o 1023), ajustar ganancia AD8832
 */
