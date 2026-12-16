import Toybox.Application;
import Toybox.Lang;
import Toybox.Test;

// Unit tests for the "fewer clicks" logic (run with monkeydo -t).
module MessagingTests {

(:testDebug)
function setQuickMessages(list as Lang.Array<Lang.String>) as Void {
    Storage.setValue(QuickMessages_valueKey, { QuickMessagesField_list => list } as Lang.Dictionary<Application.Storage.KeyType, Application.Storage.ValueType>);
}

(:testDebug)
function resetMessagingStorage() as Void {
    Storage.deleteValue(Messaging.ContactMemory_valueKey);
    Storage.deleteValue(Messaging.QuickUsage_valueKey);
    setQuickMessages(["A caminho", "Ligo já", "Ok", "Atrasado 10 min"]);
}

(:testDebug)
function sameNumbers(a as Lang.Array<Lang.Number>, b as Lang.Array<Lang.Number>) as Lang.Boolean {
    if (a.size() != b.size()) {
        return false;
    }
    for (var i = 0; i < a.size(); i++) {
        if (a[i] != b[i]) {
            return false;
        }
    }
    return true;
}

(:test)
function quickOrderWithoutUsageKeepsPhoneOrder(logger as Test.Logger) as Lang.Boolean {
    resetMessagingStorage();
    var order = Messaging.quickMessagesOrder(Messaging.quickMessages());
    logger.debug("order " + order);
    return sameNumbers(order, [0, 1, 2, 3]);
}

(:test)
function quickOrderMostSentFirstStableTies(logger as Test.Logger) as Lang.Boolean {
    resetMessagingStorage();
    Messaging.countQuickMessage("Ok");
    Messaging.countQuickMessage("Ok");
    Messaging.countQuickMessage("Atrasado 10 min");
    Messaging.countQuickMessage("Ligo já");
    var order = Messaging.quickMessagesOrder(Messaging.quickMessages());
    logger.debug("order " + order);
    // Ok (2), then Ligo já and Atrasado (1 each, phone order), then A caminho (0).
    return sameNumbers(order, [2, 1, 3, 0]);
}

(:test)
function quickUsageDropsRemovedMessages(logger as Test.Logger) as Lang.Boolean {
    resetMessagingStorage();
    Messaging.countQuickMessage("Ok");
    setQuickMessages(["A caminho", "Novo"]);
    Messaging.countQuickMessage("Novo");
    var usage = Storage.getValue(Messaging.QuickUsage_valueKey) as Lang.Dictionary;
    logger.debug("usage " + usage);
    return usage.size() == 1 && (usage["Novo"] as Lang.Number) == 1;
}

(:test)
function contactMemoryKeepsTextAcrossCallsAndLocation(logger as Test.Logger) as Lang.Boolean {
    resetMessagingStorage();
    var n = "+351910000001";
    Test.assert(Messaging.contactMemory(n) == null);
    Messaging.rememberContact(n, Messaging.ContactAction_quick, "Ok");
    Messaging.rememberContact(n, Messaging.ContactAction_call, null);
    Messaging.rememberContact(n, Messaging.ContactAction_location, null);
    var m = Messaging.contactMemory(n) as Lang.Array;
    logger.debug("memory " + m);
    return (m[0] as Lang.Number) == Messaging.ContactAction_location && "Ok".equals(m[1] as Lang.String);
}

(:test)
function contactMemoryIsBounded(logger as Test.Logger) as Lang.Boolean {
    resetMessagingStorage();
    for (var i = 0; i < Messaging.contactMemoryMaxCount + 5; i++) {
        Messaging.rememberContact("+35191" + i, Messaging.ContactAction_write, "t" + i);
    }
    var memory = Storage.getValue(Messaging.ContactMemory_valueKey) as Lang.Dictionary;
    logger.debug("size " + memory.size());
    var last = Messaging.contactMemory("+35191" + (Messaging.contactMemoryMaxCount + 4)) as Lang.Array;
    return memory.size() == Messaging.contactMemoryMaxCount && "t34".equals(last[1] as Lang.String);
}

(:test)
function contactMemoryIgnoresNullNumber(logger as Test.Logger) as Lang.Boolean {
    resetMessagingStorage();
    Messaging.rememberContact(null, Messaging.ContactAction_call, "x");
    return Storage.getValue(Messaging.ContactMemory_valueKey) == null && Messaging.contactMemory(null) == null;
}

(:test)
function contactMemorySharesNumberFormats(logger as Test.Logger) as Lang.Boolean {
    resetMessagingStorage();
    // favourites give "+351 912 345 678", recents "912345678": one contact for "Repetir"
    Messaging.rememberContact("+351 912 345 678", Messaging.ContactAction_quick, "Ok");
    var m = Messaging.contactMemory("912345678");
    var memory = Storage.getValue(Messaging.ContactMemory_valueKey) as Lang.Dictionary;
    logger.debug("memory " + memory);
    return m != null && "Ok".equals((m as Lang.Array)[1] as Lang.String) && memory.size() == 1
        && "912345678".equals(Messaging.memoryKey("00351-912-345-678"));
}

(:test)
function contactMemoryDropsLeastRecentlyUsed(logger as Test.Logger) as Lang.Boolean {
    resetMessagingStorage();
    for (var i = 0; i < Messaging.contactMemoryMaxCount; i++) {
        Messaging.rememberContact("91000" + (1000 + i), Messaging.ContactAction_write, "t" + i);
    }
    // the first contact is used again, so the second one is now the oldest
    Messaging.rememberContact("910001000", Messaging.ContactAction_call, null);
    Messaging.rememberContact("919999999", Messaging.ContactAction_write, "novo");
    var memory = Storage.getValue(Messaging.ContactMemory_valueKey) as Lang.Dictionary;
    logger.debug("size " + memory.size());
    return memory.size() == Messaging.contactMemoryMaxCount
        && Messaging.contactMemory("910001000") != null
        && Messaging.contactMemory("910001001") == null
        && Messaging.contactMemory("919999999") != null;
}

(:test)
function contactMemoryReadsOldEntries(logger as Test.Logger) as Lang.Boolean {
    resetMessagingStorage();
    // as 1.5.0 stored it: the raw number as key, no use order
    Storage.setValue(Messaging.ContactMemory_valueKey, { "+351910000009" => [Messaging.ContactAction_quick, "Antiga"] } as Lang.Dictionary<Application.Storage.KeyType, Application.Storage.ValueType>);
    var before = Messaging.contactMemory("+351910000009");
    Messaging.rememberContact("+351910000009", Messaging.ContactAction_call, null);
    var memory = Storage.getValue(Messaging.ContactMemory_valueKey) as Lang.Dictionary;
    var after = Messaging.contactMemory("910000009") as Lang.Array;
    logger.debug("memory " + memory);
    return before != null && memory.size() == 1 && (memory["910000009"] as Lang.Object or Null) != null
        && "Antiga".equals(after[1] as Lang.String) && (after[0] as Lang.Number) == Messaging.ContactAction_call;
}

// Not a check: leaves sample data for looking at the screens in the simulator.
(:test)
function seedUiData(logger as Test.Logger) as Lang.Boolean {
    Storage.clearValues();
    resetMessagingStorage();
    var phones = [
        { PhoneField_name => "Rita", PhoneField_id => "1", PhoneField_number => "+351910000001" },
        { PhoneField_name => "Pedro Santos", PhoneField_id => "2", PhoneField_number => "+351910000002" },
        { PhoneField_name => "Mãe", PhoneField_id => "3", PhoneField_number => "+351910000003" }
    ];
    // Pretend the phone app is installed, so the app opens its lists.
    Storage.setValue(CompanionInfo_valueKey, { "v" => { "n" => "1.3.0", "c" => 130 } } as Lang.Dictionary<Application.Storage.KeyType, Application.Storage.ValueType>);
    var ready = "r";
    Storage.setValue(ReadinessInfo_valueKey, { "e" => ready, "o" => ready, "r" => ready, "i" => ready, "s" => ready, "m" => ready } as Lang.Dictionary<Application.Storage.KeyType, Application.Storage.ValueType>);
    Storage.setValue(Phones_valueKey, { PhonesField_list => phones } as Lang.Dictionary<Application.Storage.KeyType, Application.Storage.ValueType>);
    Messaging.rememberContact("+351910000001", Messaging.ContactAction_quick, "A caminho");
    Messaging.rememberContact("+351910000002", Messaging.ContactAction_call, null);
    Messaging.countQuickMessage("Ok");
    Messaging.countQuickMessage("Ok");
    Messaging.countQuickMessage("Atrasado 10 min");
    return true;
}

}
