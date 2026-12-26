/*
 * Filtro notch 60 Hz con Timer1 a 1 kHz
 * Jonathan German Rodiriguez Garcia
 */

#include <Arduino.h>

// ===== Parámetros del filtro =====
float Fs = 1000.0;   // Frecuencia de muestreo (Hz)
float f0 = 60.0;     // Frecuencia a cancelar (Hz)
float Q  = 10.0;     // Factor de calidad (ajusta ancho del notch)

// Coeficientes
float b0, b1, b2, a1, a2;

// Estados del filtro
float x1 = 0, x2 = 0;
float y1 = 0, y2 = 0;

// Variable global para salida filtrada
volatile float y_out = 0;

// ===== Configuración inicial =====
void setup() {
  Serial.begin(115200);
  pinMode(A0, INPUT);

  // Calcular coeficientes del notch
  calculateNotchCoefficients();

  // ---- Configurar Timer1 ----
  cli(); // Deshabilitar interrupciones

  TCCR1A = 0;
  TCCR1B = 0;
  TCNT1  = 0;

  // Modo CTC
  TCCR1B |= (1 << WGM12);

  // Prescaler = 64
  TCCR1B |= (1 << CS11) | (1 << CS10);

  // OCR1A = (16e6)/(64*Fs) - 1
  OCR1A = 249;   // Para Fs = 1000 Hz

  // Habilitar interrupción
  TIMSK1 |= (1 << OCIE1A);

  sei(); // Habilitar interrupciones

  Serial.println("Filtro notch 60 Hz iniciado , 1 kHz Fs");
}

// ===== ISR de muestreo =====
ISR(TIMER1_COMPA_vect) {
  // Leer ADC (0–1023) y centrar en 0
  float x0 = analogRead(A0) - 512.0;

  // Aplicar filtro notch
  float y0 = b0 * x0 + b1 * x1 + b2 * x2
             - a1 * y1 - a2 * y2;

  // Actualizar estados
  x2 = x1;
  x1 = x0;
  y2 = y1;
  y1 = y0;

  // Guardar salida
  y_out = y0;
}

void loop() {
  // Imprimir la señal filtrada (re-escalada a rango ADC)
  static unsigned long lastPrint = 0;
  if (millis() - lastPrint > 20) { // imprimir cada 20 ms
    lastPrint = millis();
    Serial.print("Filtrada: ");
    Serial.println(y_out + 512.0);
  }
}

// ===== Cálculo de coeficientes =====
void calculateNotchCoefficients() {
  float omega = 2.0 * PI * f0 / Fs;
  float alpha = sin(omega) / (2.0 * Q);
  float cosw  = cos(omega);

  float a0 = 1.0 + alpha;

  b0 = 1.0 / a0;
  b1 = -2.0 * cosw / a0;
  b2 = 1.0 / a0;
  a1 = -2.0 * cosw / a0;
  a2 = (1.0 - alpha) / a0;

  Serial.println("Coeficientes notch:");
  Serial.print("b0="); Serial.println(b0, 6);
  Serial.print("b1="); Serial.println(b1, 6);
  Serial.print("b2="); Serial.println(b2, 6);
  Serial.print("a1="); Serial.println(a1, 6);
  Serial.print("a2="); Serial.println(a2, 6);
}
