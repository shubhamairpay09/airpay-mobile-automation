package com.airpay.capital.screens.apply;

import com.airpay.capital.data.CapitalExcel;
import com.airpay.capital.screens.base.BaseScreen;
import com.airpay.mobile.utilities.android.AdbCommands;
import com.airpay.mobile.utilities.context.TestContext;
import com.airpay.mobile.utilities.waits.MobileWaits;
import org.openqa.selenium.WebElement;

import java.time.Duration;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.List;

/** Home-loan screen after Work Details. Values come from Capital Excel. */
public class AdditionalDetailsScreen extends BaseScreen {

    public AdditionalDetailsScreen(TestContext context) {
        super(context);
    }

    public boolean isDisplayed() {
        return sourceContains("Additional Details");
    }

    public void fillIfDisplayed() {
        if (!isDisplayed()) {
            return;
        }
        typeBox(0, CapitalExcel.text("EmploymentMonths", "24"));
        chooseProperty(CapitalExcel.text("PropertyType", "Residential"));
        typeBox(1, CapitalExcel.text("PropertyValue", "5000000"));
        typeBox(2, CapitalExcel.text("LoanTenure", "240"));
        typeBox(3, CapitalExcel.text("Designation", "Manager"));
    }

    /** Edit texts top to bottom: employment months, property value, tenure, designation. */
    private void typeBox(int index, String value) {
        List<WebElement> boxes = boxes();
        if (value == null || value.isBlank() || index >= boxes.size() || shows(boxes.get(index), value)) {
            return;
        }
        var rect = boxes.get(index).getRect();
        String udid = context.config().get("android.udid", "");
        adbTap(rect.x + Math.max(rect.width / 2, 1), rect.y + Math.max(rect.height / 2, 1));
        AdbCommands.shell(udid, "cmd", "clipboard", "set-text", value);
        AdbCommands.shell(udid, "input", "keyevent", "279");
        boxes = boxes();
        if (index >= boxes.size() || !shows(boxes.get(index), value)) {
            AdbCommands.shell(udid, "input", "text", value.replace(" ", "%s"));
        }
        try {
            driver.hideKeyboard();
        } catch (Exception ignored) {
            // The keyboard is already closed.
        }
    }

    private void chooseProperty(String option) {
        if (option == null || option.isBlank() || propertyShows(option)) {
            return;
        }
        WebElement button = null;
        for (WebElement candidate : driver.findElements(MobileWaits.xpath("//android.widget.Button"))) {
            String desc = label(candidate);
            try {
                if (desc.contains("property type") && candidate.isDisplayed()) {
                    button = candidate;
                    break;
                }
            } catch (Exception ignored) {
                // stale
            }
        }
        if (button == null) {
            return;
        }
        var rect = button.getRect();
        adbTap(rect.x + Math.max(rect.width / 2, 1), rect.y + Math.max(rect.height / 2, 1));
        WebElement choice = firstPresent(Duration.ofSeconds(3),
                MobileWaits.xpath("//android.widget.Button[@content-desc=" + xpathLiteral(option) + "]"));
        if (choice == null) {
            return;
        }
        var choiceRect = choice.getRect();
        adbTap(choiceRect.x + Math.max(choiceRect.width / 2, 1),
                choiceRect.y + Math.max(1, Math.min(choiceRect.height / 2, choiceRect.height - 8)));
    }

    private boolean propertyShows(String option) {
        String wanted = option.toLowerCase();
        for (WebElement button : driver.findElements(MobileWaits.xpath("//android.widget.Button"))) {
            String desc = label(button);
            if (desc.contains("property type") && (desc.startsWith(wanted + ",") || desc.startsWith(wanted + " "))) {
                return true;
            }
        }
        return false;
    }

    private List<WebElement> boxes() {
        List<WebElement> boxes = new ArrayList<>();
        for (WebElement field : driver.findElements(MobileWaits.xpath("//android.widget.EditText[@clickable='true']"))) {
            try {
                if (field.isDisplayed()) {
                    boxes.add(field);
                }
            } catch (Exception ignored) {
                // stale
            }
        }
        boxes.sort(Comparator.comparingInt(field -> field.getRect().y));
        return boxes;
    }

    private static boolean shows(WebElement field, String value) {
        return label(field).replace(",", "").contains(value.replace(",", "").toLowerCase());
    }

    private static String label(WebElement field) {
        try {
            String hint = field.getAttribute("hint");
            String desc = field.getAttribute("content-desc");
            String text = field.getAttribute("text");
            return ((hint == null ? "" : hint) + " " + (desc == null ? "" : desc) + " " + (text == null ? "" : text))
                    .toLowerCase();
        } catch (Exception ignored) {
            return "";
        }
    }
}
