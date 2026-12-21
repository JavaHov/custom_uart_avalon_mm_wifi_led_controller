const ESP_IP = "http://192.168.4.1"; // Replace with your ESP module's IP address
const NUM_LEDS = 10;

// Track state of LEDs 9 down to 0 (matching DE10-Lite hardware order)
const ledStates = Array(NUM_LEDS).fill(false);

const ledRow = document.getElementById("led-row");
const buttonRow = document.getElementById("button-row");
const statusText = document.getElementById("status");

// Generate 10 LEDs and 10 Buttons dynamically (Index 9 on left -> Index 0 on right)
for (let i = NUM_LEDS - 1; i >= 0; i--) {
  // Create LED indicator
  const led = document.createElement("div");
  led.classList.add("led");
  led.id = `led-${i}`;
  ledRow.appendChild(led);

  // Create Toggle Button
  const btn = document.createElement("button");
  btn.textContent = `LEDR${i}`;
  btn.id = `btn-${i}`;
  btn.addEventListener("click", () => toggleLed(i));
  buttonRow.appendChild(btn);
}

async function toggleLed(index) {
  // 1. Toggle local state
  ledStates[index] = !ledStates[index];
  const isOn = ledStates[index];
  const stateValue = isOn ? 1 : 0;

  // 2. Update the visual UI immediately
  document.getElementById(`led-${index}`).classList.toggle("on", isOn);
  document.getElementById(`btn-${index}`).classList.toggle("active", isOn);

  // 3. Send HTTP GET command to ESP Wi-Fi module (e.g., http://192.168.1)
  try {
    statusText.textContent = `Sending: LEDR${index} -> ${isOn ? "ON" : "OFF"}...`;
    
    const response = await fetch(`${ESP_IP}/led?id=${index}&state=${stateValue}`, {
      method: "GET",
      mode: "cors" // Ensure your ESP firmware sends 'Access-Control-Allow-Origin: *'
    });

    if (!response.ok) throw new Error(`HTTP error ${response.status}`);
    statusText.textContent = `LEDR${index} is ${isOn ? "ON" : "OFF"}`;
  } catch (error) {
    statusText.textContent = `Wi-Fi Error: Could not reach ESP (${error.message})`;
    console.error("ESP Request Failed:", error);
  }
}
