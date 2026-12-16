package com.petcare.filter;

import com.petcare.utils.PublicIds;
import java.util.Map;
import org.junit.jupiter.api.Test;
import static org.junit.jupiter.api.Assertions.*;

class PublicIdFilterTest {
    @Test void decodesCompositeFieldsAndKeepsBusinessValues() {
        String service = PublicIds.code("service", 7);
        String staff = PublicIds.code("account", 9);
        String combo = PublicIds.code("combo", 5);
        var params = PublicIdFilter.decode("/customer/dat-lich", Map.of(
                "comboStaff_" + combo + "_" + service, new String[]{staff},
                "multiStaffChoice", new String[]{service + "_" + staff, ""},
                "amount", new String[]{"200000"}));
        assertArrayEquals(new String[]{"9"},params.get("comboStaff_5_7"));
        assertArrayEquals(new String[]{"7_9",""},params.get("multiStaffChoice"));
        assertEquals("200000",params.get("amount")[0]);
    }

    @Test void rejectsRawAndWrongKind() {
        String pet = PublicIds.code("pet", 7);
        for (String value : new String[]{"7",pet,"invalid"}) {
            assertThrows(IllegalArgumentException.class, () ->
                    PublicIdFilter.decode("/admin/lich-hen",Map.of("id",new String[]{value})));
        }
        assertEquals("7",PublicIdFilter.decode("/admin/thu-cung",Map.of("id",new String[]{pet})).get("id")[0]);
    }
}
