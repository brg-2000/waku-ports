document.getElementById("native-test-button")
    .addEventListener("click", async function () {

        const result = document.getElementById(
            "native-test-result"
        );

        result.textContent = "Test en cours...";

        try {
            const response =
                await browser.runtime.sendNativeMessage(
                    "com.celeste.mediabridge",
                    { type: "ping" }
                );

            result.textContent =
                "CELESTE OK\n" +
                JSON.stringify(response, null, 2);

        } catch (error) {
            result.textContent =
                "CELESTE ERREUR\n" + String(error);
        }
    });
