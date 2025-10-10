import 'dart:async';
import 'dart:convert';
import 'package:eshop_multivendor/Helper/Color.dart';
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import '../Helper/Constant.dart';
import '../Helper/Session.dart';
import '../Helper/SimBtn.dart';
import '../Helper/String.dart';
import '../Provider/UserProvider.dart';

class WithdrawPage extends StatefulWidget {
  const WithdrawPage({Key? key}) : super(key: key);

  @override
  State<WithdrawPage> createState() => _WithdrawPageState();
}

class _WithdrawPageState extends State<WithdrawPage> {
  final _amountController = TextEditingController();
  final _remarksController = TextEditingController();
  final _upiController = TextEditingController();
  final _accountHolderController = TextEditingController();
  final _accountNumberController = TextEditingController();
  final _ifscController = TextEditingController();
  final _bankNameController = TextEditingController();

  String? _withdrawMethods;
  String? _selectedAccountType;

  bool _isProgress = false;

  final List<String> withdrawMethods = ["upi", "bank"];
  final List<String> accountTypes = ["Savings", "Current"];
  Future<void> sendWithdrawRequest() async {
    if (mounted) {
      setState(() {
        _isProgress = true;
      });
    }

    try {
      var uri = Uri.parse(baseUrl + "send_withdrawal_request");
      var request = http.MultipartRequest("POST", uri);

      request.fields["user_id"] = CUR_USERID ?? "";
      request.fields["withdrawal_method"] =
          _withdrawMethods?.toLowerCase() ?? "";
      request.fields["amount"] = _amountController.text.trim();
      request.fields["remarks"] = _remarksController.text.trim();
      request.fields["payment_details"] = "{";
      if (_withdrawMethods == "upi") {
        request.fields["upi_id"] = _upiController.text.trim();
      } else if (_withdrawMethods == "bank") {
        request.fields["account_holder"] = _accountHolderController.text.trim();
        request.fields["account_number"] = _accountNumberController.text.trim();
        request.fields["account_type"] =
            _selectedAccountType?.toLowerCase() ?? "";
        request.fields["bank_name"] = _bankNameController.text.trim();
        request.fields["ifsc_code"] = _ifscController.text.trim();
      }

      request.fields["}"] = "";

      print('withdrawal data: ${request.fields}');

      request.headers.addAll({
        "Cookie": "ci_session=2d88e09b14f7ea557cafbc53c929aab5e14796ca",
        ...headers,
      });

      http.StreamedResponse response = await request.send();

      if (response.statusCode == 200) {
        var resStr = await response.stream.bytesToString();
        var getdata = json.decode(resStr);

        bool error = getdata["error"];
        String msg = getdata["message"] ?? "Something went wrong";

        if (!error) {
          if (mounted) {
            UserProvider userProvider =
                Provider.of<UserProvider>(context, listen: false);
            double currentBalance = double.parse(userProvider.curBalance);
            double withdrawnAmount =
                double.parse(_amountController.text.trim());
            double newBalance = currentBalance - withdrawnAmount;
            userProvider.setBalance(newBalance.toString());
            setState(() {
              _amountController.clear();
              _remarksController.clear();
              _upiController.clear();
              _accountHolderController.clear();
              _accountNumberController.clear();
              _ifscController.clear();
              _bankNameController.clear();
              _selectedAccountType = null;
              _withdrawMethods = null;
              _isProgress = false;
            });
          }
        } else {
          if (mounted) setState(() => _isProgress = false);
        }

        Fluttertoast.showToast(msg: msg);
      } else {
        if (mounted) setState(() => _isProgress = false);
        Fluttertoast.showToast(msg: "Server error: ${response.reasonPhrase}");
      }
    } on TimeoutException catch (_) {
      if (mounted) setState(() => _isProgress = false);
      Fluttertoast.showToast(msg: getTranslated(context, 'somethingMSg')!);
    } catch (e) {
      if (mounted) setState(() => _isProgress = false);
      Fluttertoast.showToast(msg: "Error: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: getAppBar(getTranslated(context, 'WITHDRAW')!, context),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildBalance(),
              _buildAmountField(),
              _buildMethodDropdown(),
              if (_withdrawMethods == "upi") _buildUpiFields(),
              if (_withdrawMethods == "bank") _buildBankFields(),
              _buildRemarksField(),
              SimBtn(
                size: 1.2,
                title: getTranslated(context, "WITHDRAW"),
                onBtnSelected: () {
                  _submitForm();
                  sendWithdrawRequest();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBalance() => Center(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text("${getTranslated(context, "AVAILABLE_BALANCE")}"),
            SizedBox(height: 5),
            Consumer<UserProvider>(builder: (context, userProvider, _) {
              return Text(
                  CUR_CURRENCY! +
                      " " +
                      double.parse(userProvider.curBalance).toStringAsFixed(2),
                  style: Theme.of(context).textTheme.titleLarge!.copyWith(
                      color: Theme.of(context).colorScheme.fontColor,
                      fontWeight: FontWeight.bold));
            }),
            SizedBox(height: 20),
          ],
        ),
      );

  Widget _buildAmountField() => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "${getTranslated(context, "AMOUNT")} (₹)",
          ),
          const SizedBox(height: 5),
          Container(
            height: 55,
            child: TextFormField(
              controller: _amountController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                border: OutlineInputBorder(),
                hintText: "${getTranslated(context, "ENTER_AMOUNT")}",
              ),
            ),
          ),
          const SizedBox(height: 20),
        ],
      );

  Widget _buildMethodDropdown() => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text("${getTranslated(context, "SELECT_WITHDRAW")}"),
          const SizedBox(height: 5),
          Container(
            height: 60,
            child: DropdownButtonFormField<String>(
              value: _withdrawMethods,
              decoration: const InputDecoration(border: OutlineInputBorder()),
              hint: Text("--${getTranslated(context, "SELECT_METHOD")}--"),
              items: withdrawMethods
                  .map((m) => DropdownMenuItem(value: m, child: Text(m)))
                  .toList(),
              onChanged: (v) => setState(() => _withdrawMethods = v),
            ),
          ),
          const SizedBox(height: 20),
        ],
      );

  Widget _buildUpiFields() => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text("${getTranslated(context, "UPI_SECTION")}"),
          const SizedBox(height: 5),
          Container(
            height: 55,
            child: TextFormField(
              controller: _upiController,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                hintText: "example@upi",
              ),
            ),
          ),
          const SizedBox(height: 20),
        ],
      );

  Widget _buildBankFields() => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildTextField("ACCOUNT_HOLDER_NAME", _accountHolderController),
          _buildAccountTypeDropdown(),
          _buildTextField("ACCOUNT_NUMBER", _accountNumberController,
              isNumber: true),
          _buildTextField("IFSC_CODE", _ifscController),
          _buildTextField("BANK_NAME", _bankNameController),
        ],
      );

  Widget _buildAccountTypeDropdown() => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text("${getTranslated(context, "ACCOUNT_TYPE")}"),
          const SizedBox(height: 5),
          DropdownButtonFormField<String>(
            value: _selectedAccountType,
            decoration: const InputDecoration(border: OutlineInputBorder()),
            hint: Text("--${getTranslated(context, "SELECT_ACCOUNT_TYPE")}--"),
            items: accountTypes
                .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                .toList(),
            onChanged: (v) => setState(() => _selectedAccountType = v),
          ),
          const SizedBox(height: 20),
        ],
      );

  Widget _buildTextField(String label, TextEditingController controller,
      {bool isNumber = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text("${getTranslated(context, label)}"),
        const SizedBox(height: 5),
        TextFormField(
          controller: controller,
          keyboardType: isNumber ? TextInputType.number : TextInputType.text,
          decoration: InputDecoration(
            border: const OutlineInputBorder(),
            hintText: "Enter ${getTranslated(context, label)}",
          ),
        ),
        const SizedBox(height: 20),
      ],
    );
  }

  Widget _buildRemarksField() => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text("${getTranslated(context, "REMARK")}"),
          const SizedBox(height: 5),
          TextFormField(
            controller: _remarksController,
            maxLines: 3,
            decoration: InputDecoration(
              border: OutlineInputBorder(),
              hintText: "${getTranslated(context, "ADD_ADDITIONAL")}",
            ),
          ),
          const SizedBox(height: 30),
        ],
      );

  void _submitForm() {
    if (_amountController.text == "") {
      setSnackbar("Please Enter Amount", context);
      return;
    }
    if (_withdrawMethods == "") {
      setSnackbar("Please Select Method", context);
      return;
    }

    if (_withdrawMethods == "upi") {
      if (_upiController.text == "") {
        setSnackbar("Please Enter UPI ID", context);
        return;
      }
    }
    if (_withdrawMethods == "bank") {
      if (_accountHolderController.text == "") {
        setSnackbar("Please Enter Account Holder Name", context);
        return;
      } else if (_accountHolderController.text.length < 3) {
        setSnackbar("Please Enter Atleast 3 Letter", context);
        return;
      }
      if (_ifscController.text == "") {
        setSnackbar("Please Enter IFSC Code", context);
        return;
      }
      if (_bankNameController.text == "") {
        setSnackbar("Please Enter Bank Name", context);
        return;
      } else if (_bankNameController.text.length < 3) {
        setSnackbar("Please Enter Atleast 3 Letter", context);
        return;
      }
      if (_selectedAccountType == "") {
        setSnackbar("Please Select Account Type ", context);
        return;
      }
    }
  }
}
