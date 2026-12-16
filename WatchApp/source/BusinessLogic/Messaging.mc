import Toybox.Application;
import Toybox.Communications;
import Toybox.Lang;
import Toybox.System;
import Toybox.WatchUi;

const L_MESSAGING as LogComponent = "messaging";

const QuickMessages_valueKey = quickMessagesSubject + valueKeySuffix;
const QuickMessagesField_list = "m";
const quickMessagesMaxCount = 20;
const quickMessageMaxLength = 160;

// Contact actions (call, quick message, write message), quick message list,
// confirmation and sending of text messages through the phone.
module Messaging {

// The list (favourites or recents) the contact was picked from: we return there once a message is sent.
var returnViewTag as VT.ViewTag = V_phones;

function openContactActionsView(phone as Phone) as Void {
    returnViewTag = VT.topViewStackEntry().tag;
    VT.pushView(V_contactActions, new ContactActionsView(phone), new ContactActionsDelegate(phone), WatchUi.SLIDE_LEFT);
}

function quickMessages() as Lang.Array<Lang.String> {
    var stored = Storage.getValue(QuickMessages_valueKey) as Lang.Dictionary<Lang.String, Lang.Object> or Null;
    if (stored == null) {
        return [] as Lang.Array<Lang.String>;
    }
    var list = stored[QuickMessagesField_list];
    var messages = [] as Lang.Array<Lang.String>;
    if (!(list instanceof Lang.Array)) {
        return messages;
    }
    // Defensive: accept only short strings, and not too many of them.
    var items = list as Lang.Array;
    for (var i = 0; i < items.size() && messages.size() < quickMessagesMaxCount; i++) {
        var item = items[i];
        if (item instanceof Lang.String) {
            var text = item as Lang.String;
            if (text.length() > quickMessageMaxLength) {
                text = text.substring(0, quickMessageMaxLength) as Lang.String;
            }
            messages.add(text);
        }
    }
    return messages;
}

(:noReadiness)
function preflightMessages() as Lang.Boolean {
    return true;
}

(:readiness)
function preflightMessages() as Lang.Boolean {
    var readiness = ReadinessInfoManip.readiness(ReadinessField_messages) as Lang.String or Null;
    if (readiness == null) {
        // The phone app predates messaging: let the request go through.
        return true;
    }
    if (readiness.equals(ReadinessValue_ready)) {
        return true;
    }
    return Req.preflightReadiness(ReadinessField_messages, Rez.Strings.readinessMessages);
}

// Shows the confirmation screen; GPS there sends the message.
// [quickIndex] identifies a quick message: the phone then sends its full text (with emojis).
function confirmAndSend(phone as Phone, text as Lang.String, quickIndex as Lang.Number or Null) as Void {
    VT.pushView(V_confirmMessage, new ConfirmMessageView(phone, text), new ConfirmMessageDelegate(phone, text, quickIndex), WatchUi.SLIDE_LEFT);
}

// Leaves the message screens for the list the contact came from, shows the status screen and sends.
function sendMessage(phone as Phone, text as Lang.String, quickIndex as Lang.Number or Null) as Void {
    var statusView = new MessageStatusView();
    var parentTag = returnViewTag;
    if (VT.viewStackEntryWithTag(parentTag) == null) {
        parentTag = V_contactActions;
    }
    VT.popToViewAndPushView(parentTag, V_messageStatus, statusView, new MessageStatusDelegate(), WatchUi.SLIDE_LEFT);

    var number = getPhoneNumber(phone);
    if (number == null) {
        statusView.setFailed(null);
        return;
    }
    if (debug) { _3(L_MESSAGING, "send", number); }
    var action = currentAction;
    currentAction = null;
    var msg = {
        cmdK => Cmd_sendSms,
        SmsArgsK_number => number,
        SmsArgsK_text => text
    } as Lang.Dictionary<Communications.TransmitKeyType, Communications.TransmitType>;
    if (quickIndex != null) {
        msg[SmsArgsK_quickIndex] = quickIndex;
    }
    // Retransmissions reuse the same id, so the phone sends the message once.
    var requestId = System.getTimer();
    msg[SmsArgsK_requestId] = requestId;
    pendingSmsId = requestId;
    pendingStatusView = statusView;
    Req.transmitWithRetry("sms", msg, new SendMessageListener(statusView));
    // Only after sending: remember it for "Repetir" (not a location: it would be stale) and for
    // the quick messages order. These never stop a message (see storeMemory).
    if (action != null) {
        rememberContact(number, action, action == ContactAction_location ? null : text);
    }
    if (quickIndex != null) {
        countQuickMessage(text);
    }
}

// The message waiting for its result from the phone.
var pendingSmsId as Lang.Number or Null = null;
var pendingStatusView as MessageStatusView or Null = null;

// Error codes reported by the phone (SmsResultArgs_error); keep in sync with SmsSender.kt.
const SmsError_phone = 1;
const SmsError_noService = 2;
const SmsError_disabled = 3;
const SmsError_permission = 4;
const SmsError_number = 5;
const SmsError_rate = 6;
const SmsError_tooLong = 7;
const SmsError_quickChanged = 8;

// The phone's report of the actual sending. "SMS enviada" is already shown once the phone got
// the request, so only a failure changes what the user sees: the watch vibrates and says why,
// even if it already went back to the contact list.
function handleSmsResult(args as Lang.Object or Null) as Void {
    if (!(args instanceof Lang.Dictionary)) {
        return;
    }
    var dict = args as Lang.Dictionary;
    var id = pendingSmsId;
    if (id == null || !id.equals(dict[SmsResultArgs_requestId] as Lang.Object or Null)) {
        if (debug) { _2(L_MESSAGING, "staleSmsResult"); }
        return;
    }
    var view = pendingStatusView;
    pendingSmsId = null;
    pendingStatusView = null;
    var error = dict[SmsResultArgs_error] as Lang.Object or Null;
    if (error == null) {
        // Normally the "sent" state is already on screen; this covers a result that came first.
        if (view != null) {
            view.setState(MESSAGE_SENT);
        }
        return;
    }
    if (debug) { _3(L_MESSAGING, "smsError", error); }
    var reason = smsErrorReason(error);
    if (view != null && VT.topView() == view) {
        view.setFailed(reason);
        return;
    }
    var failedView = new MessageStatusView();
    failedView.setFailed(reason);
    VT.pushView(V_messageStatus, failedView, new MessageStatusDelegate(), WatchUi.SLIDE_LEFT);
}

function smsErrorReason(error as Lang.Object) as StringOrResource {
    switch (error) {
        case SmsError_noService: { return Rez.Strings.smsErrorNoService; }
        case SmsError_disabled: { return Rez.Strings.smsErrorDisabled; }
        case SmsError_permission: { return Rez.Strings.smsErrorPermission; }
        case SmsError_number: { return Rez.Strings.smsErrorNumber; }
        case SmsError_rate: { return Rez.Strings.smsErrorRate; }
        case SmsError_tooLong: { return Rez.Strings.smsErrorTooLong; }
        case SmsError_quickChanged: { return Rez.Strings.smsErrorQuickChanged; }
        default: { return Rez.Strings.smsErrorPhone; }
    }
}

class SendMessageListener extends Communications.ConnectionListener {
    private var statusView as MessageStatusView;

    function initialize(statusView as MessageStatusView) {
        ConnectionListener.initialize();
        self.statusView = statusView;
    }

    // The phone got the request; its own result follows in InCmd_smsResult.
    function onComplete() as Void {
        if (debug) { _2(L_MESSAGING, "sent"); }
        statusView.setState(MESSAGE_SENT);
    }

    function onError() as Void {
        if (debug) { _2(L_MESSAGING, "failed"); }
        if (pendingStatusView == statusView) {
            pendingSmsId = null;
            pendingStatusView = null;
        }
        statusView.setFailed(Rez.Strings.smsErrorNoConnection);
    }
}

// MARK: Contact actions

// What was last done with each contact, so the actions menu can offer it first:
// key -> [action, last message text or null, use order]. The key is the number's last 9 digits
// (memoryKey), so "+351 912 345 678" in favourites and "912345678" in recents are one contact.
// Entries written by 1.5.0 have no use order and a raw number as key; they still work.
const ContactMemory_valueKey = "msgC";
const contactMemoryMaxCount = 30;
// How often each quick message was sent: display text -> count.
const QuickUsage_valueKey = "msgQ";

const ContactAction_call = 0;
const ContactAction_quick = 1;
const ContactAction_write = 2;
const ContactAction_location = 3;
const ContactAction_repeat = 4;

// The action chosen in the open contact actions menu (null: the message did not start there).
var currentAction as Lang.Number or Null = null;

function loadStoredDictionary(key as Lang.String) as Lang.Dictionary {
    var stored = Storage.getValue(key);
    if (stored instanceof Lang.Dictionary) {
        return stored as Lang.Dictionary;
    }
    return {} as Lang.Dictionary;
}

// The last 9 digits of [number] (all of them if fewer; the number itself if it has none).
function memoryKey(number as Lang.String) as Lang.String {
    var chars = number.toCharArray();
    var digits = "";
    for (var i = 0; i < chars.size(); i++) {
        if (chars[i] >= '0' && chars[i] <= '9') {
            digits += chars[i].toString();
        }
    }
    if (digits.length() == 0) {
        return number;
    }
    return digits.length() > 9 ? digits.substring(digits.length() - 9, null) as Lang.String : digits;
}

// The stored entry for [number]: by its key, or by the raw number (1.5.0 entries).
function memoryEntry(memory as Lang.Dictionary, number as Lang.String) as Lang.Array or Null {
    var entry = memory[memoryKey(number)];
    if (!(entry instanceof Lang.Array)) {
        entry = memory[number];
    }
    if (entry instanceof Lang.Array && (entry as Lang.Array).size() >= 2) {
        return entry as Lang.Array;
    }
    return null;
}

// [action, text, ...] remembered for [number], or null.
function contactMemory(number as Lang.String or Null) as Lang.Array or Null {
    if (number == null) {
        return null;
    }
    return memoryEntry(loadStoredDictionary(ContactMemory_valueKey), number);
}

// Use order of a stored entry (0 for 1.5.0 entries, which count as the oldest).
function memoryOrder(entry as Lang.Object or Null) as Lang.Number {
    if (entry instanceof Lang.Array && (entry as Lang.Array).size() >= 3 && (entry as Lang.Array)[2] instanceof Lang.Number) {
        return (entry as Lang.Array)[2] as Lang.Number;
    }
    return 0;
}

// Storage.setValue that never throws: with the watch storage full, remembering a contact must
// not stop a call or a message. Returns false if nothing was stored.
function storeMemory(key as Lang.String, value as Storage.ValueType) as Lang.Boolean {
    try {
        Storage.setValue(key, value);
        return true;
    } catch (e) {
        if (debug) { _3(L_MESSAGING, "storeFailed", key); }
        return false;
    }
}

// Remembers [action] for [number]; [text] replaces the last message unless it is null.
function rememberContact(number as Lang.String or Null, action as Lang.Number, text as Lang.String or Null) as Void {
    if (number == null) {
        return;
    }
    var memory = loadStoredDictionary(ContactMemory_valueKey);
    var key = memoryKey(number);
    var old = memoryEntry(memory, number);
    if (text == null && old != null) {
        text = old[1] as Lang.String or Null;
    }
    memory.remove(number);      // a 1.5.0 entry moves to its key
    // Over the limit, the contact used longest ago goes (not an arbitrary one).
    var keys = memory.keys();
    var newest = 0;
    var oldestKey = null as Lang.Object or Null;
    var oldestOrder = 0;
    for (var i = 0; i < keys.size(); i++) {
        var k = keys[i] as Lang.Object;
        var order = memoryOrder(memory[k] as Lang.Object or Null);
        if (order > newest) {
            newest = order;
        }
        if (!k.equals(key) && (oldestKey == null || order < oldestOrder)) {
            oldestKey = k;
            oldestOrder = order;
        }
    }
    if ((memory[key] as Lang.Object or Null) == null && memory.size() >= contactMemoryMaxCount && oldestKey != null) {
        memory.remove(oldestKey);
    }
    memory[key] = [action, text, newest + 1];
    storeMemory(ContactMemory_valueKey, memory as Storage.ValueType);
}

// Counts a sent quick message; entries of messages no longer in the list are dropped.
function countQuickMessage(text as Lang.String) as Void {
    var usage = loadStoredDictionary(QuickUsage_valueKey);
    var messages = quickMessages();
    var counts = {} as Lang.Dictionary;
    for (var i = 0; i < messages.size(); i++) {
        var count = usage[messages[i]];
        if (count instanceof Lang.Number) {
            counts[messages[i]] = count;
        }
    }
    var current = counts[text];
    counts[text] = (current instanceof Lang.Number ? current as Lang.Number : 0) + 1;
    storeMemory(QuickUsage_valueKey, counts as Storage.ValueType);
}

// Indexes of [messages], most sent first (ties keep the phone's order).
function quickMessagesOrder(messages as Lang.Array<Lang.String>) as Lang.Array<Lang.Number> {
    var usage = loadStoredDictionary(QuickUsage_valueKey);
    var order = [] as Lang.Array<Lang.Number>;
    var counts = [] as Lang.Array<Lang.Number>;
    for (var i = 0; i < messages.size(); i++) {
        var count = usage[messages[i]];
        var c = count instanceof Lang.Number ? count as Lang.Number : 0;
        var at = order.size();
        while (at > 0 && counts[at - 1] < c) {
            at--;
        }
        order = order.slice(0, at).addAll([i]).addAll(order.slice(at, null));
        counts = counts.slice(0, at).addAll([c]).addAll(counts.slice(at, null));
    }
    return order;
}

class ContactActionsView extends WatchUi.Menu2 {
    function initialize(phone as Phone) {
        Menu2.initialize({ :title => getPhoneName(phone) });
        var memory = contactMemory(getPhoneNumber(phone));
        var lastText = memory != null ? memory[1] as Lang.String or Null : null;
        var offset = 0;
        if (lastText != null) {
            addItem(new WatchUi.MenuItem(Rez.Strings.actionRepeat, lastText, :repeat, null));
            offset = 1;
        }
        addItem(new WatchUi.MenuItem(Rez.Strings.actionCall, getPhoneNumber(phone), :call, null));
        addItem(new WatchUi.MenuItem(Rez.Strings.actionQuickMessage, null, :quick, null));
        addItem(new WatchUi.MenuItem(Rez.Strings.actionWriteMessage, null, :write, null));
        addItem(new WatchUi.MenuItem(Rez.Strings.actionSendLocation, null, :location, null));
        // Start on the action last used with this contact.
        if (memory != null) {
            var action = memory[0];
            if (action == ContactAction_repeat) {
                setFocus(lastText != null ? 0 : offset + ContactAction_quick);
            } else if (action instanceof Lang.Number && action >= 0 && action <= ContactAction_location) {
                setFocus(offset + (action as Lang.Number));
            }
        }
    }
}

class ContactActionsDelegate extends WatchUi.Menu2InputDelegate {
    private var phone as Phone;

    function initialize(phone as Phone) {
        Menu2InputDelegate.initialize();
        self.phone = phone;
    }

    function onSelect(item as WatchUi.MenuItem) as Void {
        var id = item.getId();
        var number = getPhoneNumber(phone);
        if (id == :call) {
            rememberContact(number, ContactAction_call, null);
            // Leave the actions so that the call returns to the list it was started from.
            VT.popView(WatchUi.SLIDE_IMMEDIATE);
            Req.scheduleCall(phone);
            return;
        }
        if (!preflightMessages()) {
            return;
        }
        currentAction = id == :repeat ? ContactAction_repeat
            : id == :quick ? ContactAction_quick
            : id == :write ? ContactAction_write
            : ContactAction_location;
        if (id == :repeat) {
            var memory = contactMemory(number);
            var text = memory != null ? memory[1] as Lang.String or Null : null;
            if (text == null) {
                return;
            }
            // A quick message still in the list goes as one, so the phone adds its emojis back.
            var quickIndex = quickMessages().indexOf(text);
            confirmAndSend(phone, text, quickIndex >= 0 ? quickIndex : null);
        } else if (id == :quick) {
            VT.pushView(V_quickMessages, new QuickMessagesView(phone), new QuickMessagesDelegate(phone), WatchUi.SLIDE_LEFT);
        } else if (id == :write) {
            var keyboard = new KeyboardView(phone);
            VT.pushView(V_keyboard, keyboard, new KeyboardDelegate(keyboard), WatchUi.SLIDE_LEFT);
        } else if (id == :location) {
            openSendLocation(phone);
        }
    }

    function onBack() as Void {
        VT.popView(WatchUi.SLIDE_RIGHT);
    }
}

// MARK: Quick messages

class QuickMessagesView extends WatchUi.Menu2 {
    // The title says who gets the message (and "Mensagem rápida" did not fit beside the sub-window).
    function initialize(phone as Phone) {
        Menu2.initialize({ :title => getPhoneName(phone) });
        var messages = quickMessages();
        if (messages.size() == 0) {
            addItem(new WatchUi.MenuItem(Rez.Strings.noQuickMessages, Rez.Strings.noQuickMessagesHint, :none, null));
            return;
        }
        // Most sent first; the item id stays the phone's index.
        var order = quickMessagesOrder(messages);
        for (var i = 0; i < order.size(); i++) {
            addItem(new WatchUi.MenuItem(messages[order[i]], null, order[i], null));
        }
    }
}

class QuickMessagesDelegate extends WatchUi.Menu2InputDelegate {
    private var phone as Phone;

    function initialize(phone as Phone) {
        Menu2InputDelegate.initialize();
        self.phone = phone;
    }

    function onSelect(item as WatchUi.MenuItem) as Void {
        var id = item.getId();
        if (!(id instanceof Lang.Number)) {
            return;
        }
        var messages = quickMessages();
        var index = id as Lang.Number;
        if (index >= messages.size()) {
            return;
        }
        confirmAndSend(phone, messages[index], index);
    }

    function onBack() as Void {
        VT.popView(WatchUi.SLIDE_RIGHT);
    }
}

}
